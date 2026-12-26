locals {
  default_tags = {
    Project     = var.project_name
    Environment = "lab"
    Owner       = var.owner
    ManagedBy   = "terraform"
  }

  allowed_accounts = length(var.allowed_account_ids) > 0 ? var.allowed_account_ids : null
}

provider "aws" {
  region              = var.aws_region
  allowed_account_ids = local.allowed_accounts

  default_tags {
    tags = local.default_tags
  }
}

# Replica region provider — used for S3 cross-region replication destination
provider "aws" {
  alias               = "replica"
  region              = var.replica_region
  allowed_account_ids = local.allowed_accounts

  default_tags {
    tags = local.default_tags
  }
}
