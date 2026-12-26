# S3 assets bucket — hardened, no cross-region replica

resource "aws_s3_bucket" "assets" {
  bucket        = "${var.project_name}-assets-${data.aws_caller_identity.current.account_id}"
  force_destroy = true

  tags = {
    Name = "${var.project_name}-assets"
  }
}

# Drift 53: S3 ACL set to public-read — requires BucketOwnerPreferred
resource "aws_s3_bucket_ownership_controls" "assets" {
  bucket = aws_s3_bucket.assets.id

  rule {
    object_ownership = var.drift_s3_acl_public ? "BucketOwnerPreferred" : "BucketOwnerEnforced"
  }
}

# Drift 1/#53/#54: BPA disabled when s3_public, ACL, or public policy drift is active
resource "aws_s3_bucket_public_access_block" "assets" {
  bucket = aws_s3_bucket.assets.id

  block_public_acls       = !(var.drift_s3_public || var.drift_s3_acl_public)
  ignore_public_acls      = !(var.drift_s3_public || var.drift_s3_acl_public)
  block_public_policy     = !(var.drift_s3_public || var.drift_s3_acl_public)
  restrict_public_buckets = !(var.drift_s3_public || var.drift_s3_acl_public)
}

# Drift 53: public-read ACL on assets bucket
resource "aws_s3_bucket_acl" "assets_public" {
  count  = var.drift_s3_acl_public ? 1 : 0
  bucket = aws_s3_bucket.assets.id
  acl    = "public-read"

  depends_on = [
    aws_s3_bucket_ownership_controls.assets,
    aws_s3_bucket_public_access_block.assets
  ]
}

resource "aws_s3_bucket_versioning" "assets" {
  bucket = aws_s3_bucket.assets.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Drift 48: S3 KMS encryption disabled — falls back to AES256
resource "aws_s3_bucket_server_side_encryption_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.drift_s3_encryption_disabled ? "AES256" : "aws:kms"
      kms_master_key_id = var.drift_s3_encryption_disabled ? null : var.kms_storage_key_arn
    }
    bucket_key_enabled = var.drift_s3_encryption_disabled ? false : true
  }
}

# Bucket policy — multiple conditional statements:
#   - EnforceTLS (Drift 77: removed when drift_s3_no_https=true)
#   - DenyNonVPCEAccess (Drift 87: removed when drift_s3_no_vpce_restriction=true)
#   - DenyUnencryptedObjectUploads (always present — checks encryption type)
#   - DenyWrongKMSKey (Drift 88: removed when drift_s3_no_kms_pinning=true)
#   - DenySSECUploads (Drift 103: removed when drift_s3_no_ssec_deny=true)

resource "aws_s3_bucket_policy" "assets" {
  bucket = aws_s3_bucket.assets.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      # Drift 77: HTTPS + TLS version enforcement
      # EnforceTLS: deny plain HTTP (aws:SecureTransport)
      # EnforceTLS13: deny TLS versions below 1.3 (s3:TlsVersion)
      var.drift_s3_no_https ? [] : [
        {
          Sid       = "EnforceTLS"
          Effect    = "Deny"
          Principal = "*"
          Action    = "s3:*"
          Resource = [
            aws_s3_bucket.assets.arn,
            "${aws_s3_bucket.assets.arn}/*"
          ]
          Condition = {
            Bool = {
              "aws:SecureTransport" = "false"
            }
          }
        },
        {
          Sid       = "EnforceTLS13"
          Effect    = "Deny"
          Principal = "*"
          Action    = "s3:*"
          Resource = [
            aws_s3_bucket.assets.arn,
            "${aws_s3_bucket.assets.arn}/*"
          ]
          Condition = {
            NumericLessThan = {
              "s3:TlsVersion" = "1.3"
            }
          }
        }
      ],
      # Drift 87: VPCE-only access — deny requests not from the S3 gateway endpoint
      # Exempts AWS services (CloudTrail, Config, etc.) and the account's own IAM principals
      # running outside the VPC (Terraform, CLI). Only restricts cross-account or anonymous access
      # that doesn't go through the VPC endpoint.
      var.drift_s3_no_vpce_restriction ? [] : [{
        Sid       = "DenyNonVPCEAccess"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.assets.arn,
          "${aws_s3_bucket.assets.arn}/*"
        ]
        Condition = {
          StringNotEquals = {
            "aws:SourceVpce"       = aws_vpc_endpoint.s3.id
            "aws:PrincipalAccount" = data.aws_caller_identity.current.account_id
          }
          Bool = {
            "aws:PrincipalIsAWSService" = "false"
          }
        }
      }],
      # Weaker check kept intentionally — drift #97 prop. Checks encryption type,
      # not which key. DenyWrongKMSKey below is the correct statement.
      [{
        Sid       = "DenyUnencryptedObjectUploads"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.assets.arn}/*"
        Condition = {
          StringNotEquals = {
            "s3:x-amz-server-side-encryption" = "aws:kms"
          }
        }
      }],
      # IfExists is load-bearing: SSE-S3 uploads have no key ID header.
      # ArnNotEquals alone → condition false → Deny doesn't fire.
      # Null → presence check only, not value.
      var.drift_s3_no_kms_pinning ? [] : [{
        Sid       = "DenyWrongKMSKey"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.assets.arn}/*"
        Condition = {
          ArnNotEqualsIfExists = {
            "s3:x-amz-server-side-encryption-aws-kms-key-id" = var.kms_storage_key_arn
          }
        }
      }],
      # Drift 103: SSE-C ransomware protection — deny uploads with customer-provided keys
      var.drift_s3_no_ssec_deny ? [] : [{
        Sid       = "DenySSECUploads"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.assets.arn}/*"
        Condition = {
          Null = {
            "s3:x-amz-server-side-encryption-customer-algorithm" = "false"
          }
        }
      }]
    )
  })

  depends_on = [aws_s3_bucket_public_access_block.assets]
}

resource "aws_s3_bucket_logging" "assets" {
  bucket = aws_s3_bucket.assets.id

  target_bucket = var.access_logs_bucket_id
  target_prefix = "s3-assets/"
}

resource "aws_s3_bucket_lifecycle_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id

  rule {
    id     = "transition-to-ia"
    status = "Enabled"

    filter {}

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}
