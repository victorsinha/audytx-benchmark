# IAM role + ECR repo + Pod Identity association for the periscope-server
# itself, running on the periscope-demo cluster.
#
# Mirrors the v1.1 cluster-rbac.md AWS Access (v1.1+) recipe:
#   - EKS read perms for the Cluster Access page (#178)
#   - IAM read perms for the AWS Access tab + reverse lookup (#187)
#   - Inspector v2 read perms for the Security tab (#164/#165/#166)
#   - SSM + EC2 catalog perms for EKS upgrade-insights + AMI drift surface
#
# The role is wired to the periscope/periscope SA via Pod Identity. Helm
# values reference the role ARN via terraform output (see bootstrap.sh).

provider "aws" {
  region = var.region
}

data "aws_eks_cluster" "demo" {
  name = var.cluster_name
}

data "aws_caller_identity" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
}

# ── IAM role (Pod Identity trust) ────────────────────────────────────
resource "aws_iam_role" "periscope" {
  name = "${var.cluster_name}-periscope"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })

  tags = var.tags
}

# ── AWS Access (v1.1) — EKS + IAM read perms ────────────────────────
resource "aws_iam_policy" "aws_access" {
  name        = "${var.cluster_name}-periscope-aws-access"
  description = "Periscope v1.1 AWS Access surface — EKS Access Entries + Pod Identity + IRSA + IAM policy resolution + cluster reads."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EKSReadCluster"
        Effect = "Allow"
        Action = [
          "eks:ListClusters",
          "eks:DescribeCluster",
          "eks:DescribeClusterVersions",
          "eks:ListAddons",
          "eks:DescribeAddon",
          "eks:DescribeAddonVersions",
          "eks:DescribeAddonConfiguration",
          "eks:ListNodegroups",
          "eks:DescribeNodegroup",
          "eks:ListUpdates",
          "eks:DescribeUpdate",
          "eks:ListInsights",
          "eks:DescribeInsight",
          "eks:ListIdentityProviderConfigs",
          "eks:DescribeIdentityProviderConfig",
          "eks:ListAccessEntries",
          "eks:DescribeAccessEntry",
          "eks:ListAssociatedAccessPolicies",
          "eks:ListPodIdentityAssociations",
          "eks:DescribePodIdentityAssociation",
        ]
        Resource = "*"
      },
      {
        # AWS Access tab + reverse lookup (#187) — read every IAM
        # policy attached to a role plus the role itself.
        Sid    = "IAMRoleAndPolicyRead"
        Effect = "Allow"
        Action = [
          "iam:GetRole",
          "iam:ListRolePolicies",
          "iam:GetRolePolicy",
          "iam:ListAttachedRolePolicies",
          "iam:GetPolicy",
          "iam:GetPolicyVersion",
        ]
        Resource = "*"
      },
      {
        # Node AMI drift detection (EKS upgrade-insights).
        Sid    = "SSMReadEKSAMICatalog"
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath",
        ]
        Resource = [
          "arn:aws:ssm:*::parameter/aws/service/eks/optimized-ami/*",
          "arn:aws:ssm:*::parameter/aws/service/bottlerocket/*",
        ]
      },
      {
        Sid    = "EC2DescribeForAMIAndInstances"
        Effect = "Allow"
        Action = [
          "ec2:DescribeImages",
          "ec2:DescribeInstances",
          "ec2:DescribeInstanceTypes",
          "ec2:DescribeTags",
        ]
        Resource = "*"
      },
      {
        Sid      = "STSWhoAmI"
        Effect   = "Allow"
        Action   = "sts:GetCallerIdentity"
        Resource = "*"
      },
      {
        # Powers the capabilities-probe "exact missing-perms" list on
        # the LockedFeaturePane (PERISCOPE_AWS_ACCESS_IAM_PROBE=true).
        # Without this, the SPA falls back to a generic note instead
        # of telling operators precisely which IAM action they're missing.
        Sid      = "IAMSimulateForCapabilitiesProbe"
        Effect   = "Allow"
        Action   = "iam:SimulatePrincipalPolicy"
        Resource = "*"
      },
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "aws_access" {
  role       = aws_iam_role.periscope.name
  policy_arn = aws_iam_policy.aws_access.arn
}

# ── Security/CVE surface — Inspector v2 reads ────────────────────────
resource "aws_iam_policy" "inspector2" {
  name        = "${var.cluster_name}-periscope-inspector2"
  description = "Inspector v2 read access for Periscope CVE surface (#164/#165/#166)."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "Inspector2Read"
      Effect = "Allow"
      Action = [
        "inspector2:ListFindings",
        "inspector2:GetFindings",
        "inspector2:BatchGetFindingDetails",
        "inspector2:ListCoverage",
        "inspector2:ListCoverageStatistics",
        "inspector2:DescribeOrganizationConfiguration",
        "inspector2:BatchGetAccountStatus",
      ]
      # Inspector v2 ListFindings doesn't support resource-level scoping.
      # Scope is bounded by aws_inspector2_enabler in terraform/cluster/.
      Resource = "*"
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "inspector2" {
  role       = aws_iam_role.periscope.name
  policy_arn = aws_iam_policy.inspector2.arn
}

# ── Pod Identity association ─────────────────────────────────────────
# Wires the role above to the periscope/periscope SA. The Helm chart
# creates the SA (serviceAccount.create=true, name=periscope,
# podIdentity.enabled=true).
resource "aws_eks_pod_identity_association" "periscope" {
  cluster_name    = var.cluster_name
  namespace       = var.periscope_namespace
  service_account = var.periscope_service_account
  role_arn        = aws_iam_role.periscope.arn

  tags = var.tags
}

# ── ECR repo for periscope-server (optional) ─────────────────────────
# The 4 ECR repos in terraform/cluster/ host the vulnerable workloads
# the security fixtures push.
#
# This separate repo is provided for operators who want to push their
# own locally-built periscope-server image (e.g. a fork). Most
# installs pull the published image straight from
# ghcr.io/gnana997/periscope:<tag> via the Helm chart and never push
# anything here — the repo is harmless empty.
resource "aws_ecr_repository" "periscope" {
  name                 = "${var.cluster_name}/periscope"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = merge(var.tags, {
    Purpose = "periscope-server-image"
  })
}

resource "aws_ecr_lifecycle_policy" "periscope" {
  repository = aws_ecr_repository.periscope.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep last 10 images, expire older."
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 10
      }
      action = { type = "expire" }
    }]
  })
}
