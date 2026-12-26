# ⚠️ INTENTIONALLY INSECURE — sandbox AWS accounts only.
# The fixture overlays under terraform/fixtures/ wire IAM antipatterns
# (broad wildcards, dual-source bindings, orphan roles) into this cluster.
# DO NOT apply against an account that runs production workloads.

locals {
  cluster_name = var.cluster_name
  vpc_cidr     = "10.0.0.0/16"
  azs          = slice(data.aws_availability_zones.available.names, 0, 2)

  tags = merge(var.tags, {
    Cluster = local.cluster_name
  })
}

provider "aws" {
  region = var.region
}

data "aws_availability_zones" "available" {
  state = "available"
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

data "aws_caller_identity" "current" {}

# ── VPC ──────────────────────────────────────────────────────────────────
# Two AZs (not three) — keeps cost down for a demo cluster while still
# meeting EKS's requirement for >= 2 subnets across distinct AZs.
# Single NAT gateway saves ~$0.09/hr vs the module's default 3-AZ HA mode.

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${local.cluster_name}-vpc"
  cidr = local.vpc_cidr
  azs  = local.azs

  private_subnets = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 4, k)]
  public_subnets  = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 8, k + 48)]

  enable_nat_gateway   = true
  single_nat_gateway   = true
  enable_dns_hostnames = true
  enable_dns_support   = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
  }

  tags = local.tags
}

# ── AMI release version (for the node group) ────────────────────────────
# When var.ami_release_version is empty, resolve the SSM-recommended
# latest. The "current" path always points at the newest release AWS has
# blessed for this minor version. Pin via tfvars for drift demos.

data "aws_ssm_parameter" "ami_release_version_latest" {
  name = "/aws/service/eks/optimized-ami/${var.kubernetes_version}/amazon-linux-2023/x86_64/standard/recommended/release_version"
}

# ── EKS cluster ─────────────────────────────────────────────────────────
# authentication_mode = "API_AND_CONFIG_MAP" is REQUIRED for the v1.1
# aws-auth diff feature — the newer "API"-only default disables aws-auth
# entirely and the migration-health chip becomes meaningless.
#
# enable_cluster_creator_admin_permissions auto-creates an Access Entry
# for the caller (the IAM principal running terraform apply) so you can
# kubectl into the cluster without an extra aws-auth fight after create.
#
# use_latest_ami_release_version = false is critical when var.ami_release_version
# is set — the v21 module's default `true` will silently override the pin.

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = local.cluster_name
  kubernetes_version = var.kubernetes_version

  authentication_mode                      = "API_AND_CONFIG_MAP"
  endpoint_public_access                   = true
  enable_cluster_creator_admin_permissions = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Required for the IRSA antipatterns (#9, #12) — without this, the
  # OIDC provider isn't created and IRSA trust policies have nowhere
  # to point. Pod Identity doesn't need it, but we want both surfaces.
  enable_irsa = true

  addons = {
    coredns = {
      addon_version = var.coredns_version
    }
    kube-proxy = {
      addon_version = var.kube_proxy_version
    }
    vpc-cni = {
      addon_version  = var.vpc_cni_version
      before_compute = true
    }
    # ── The dual-source antipattern (#10) REQUIRES this add-on ─────────
    # Pod Identity wins over IRSA at runtime _iff_ the eks-pod-identity-agent
    # is operational. If you uninstall it post-bootstrap, IRSA silently
    # takes back over and the demo loses its punch.
    eks-pod-identity-agent = {
      before_compute = true
    }
    aws-ebs-csi-driver = {
      addon_version = var.ebs_csi_version
      pod_identity_association = [{
        role_arn        = module.ebs_csi_role.role_arn
        service_account = "ebs-csi-controller-sa"
      }]
    }
  }

  eks_managed_node_groups = {
    general = {
      ami_type                       = "AL2023_x86_64_STANDARD"
      release_version                = var.ami_release_version != "" ? var.ami_release_version : data.aws_ssm_parameter.ami_release_version_latest.value
      use_latest_ami_release_version = false
      instance_types                 = [var.node_instance_type]
      min_size                       = 1
      max_size                       = var.node_desired_size + 1
      desired_size                   = var.node_desired_size

      labels = {
        role = "general"
      }
    }
  }

  tags = local.tags
}

# ── EBS CSI driver role (Pod Identity) ──────────────────────────────────
# Clean Pod Identity control example, separate from the antipattern roles
# the fixture overlay creates. Doubles as evidence in screenshots that
# "this cluster has clean Pod Identity wiring too — the broken cases below
# are intentional".

module "ebs_csi_role" {
  source = "./modules/iam-role"

  name                  = "${local.cluster_name}-ebs-csi"
  trust_type            = "pod-identity"
  managed_policy_arns   = ["arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"]
  tags                  = local.tags
}
