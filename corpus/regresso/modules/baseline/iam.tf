# ---------------------------------------------------------------------------
# Drift 60: IAM user with overly broad privileges
#   Secure: scoped S3 auditor (read objects, list buckets, read configs)
#   Drifted: full S3 access (s3:*)
# ---------------------------------------------------------------------------

resource "aws_iam_user" "s3_auditor" {
  name = "${var.project_name}-s3-data-auditor"
  path = "/regresso/"

  tags = {
    Name    = "${var.project_name}-s3-data-auditor"
    Project = var.project_name
  }
}

resource "aws_iam_user_policy" "s3_auditor" {
  name = "${var.project_name}-s3-auditor-policy"
  user = aws_iam_user.s3_auditor.name

  policy = var.drift_iam_user_admin ? jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "FullS3Access"
      Effect   = "Allow"
      Action   = "s3:*"
      Resource = "*"
    }]
    }) : jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListBuckets"
        Effect   = "Allow"
        Action   = "s3:ListAllMyBuckets"
        Resource = "arn:aws:s3:::*"
      },
      {
        Sid    = "AuditBucketConfigs"
        Effect = "Allow"
        Action = [
          "s3:GetBucketPolicy",
          "s3:GetBucketAcl",
          "s3:GetBucketVersioning",
          "s3:GetBucketEncryption",
          "s3:GetBucketPublicAccessBlock",
          "s3:GetBucketLogging",
          "s3:ListBucket"
        ]
        Resource = "arn:aws:s3:::${var.project_name}-*"
      },
      {
        Sid      = "ReadObjects"
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "arn:aws:s3:::${var.project_name}-*/*"
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# Drift 61: IAM group with admin privileges
#   Secure: scoped EC2 developer permissions (instances, SGs, volumes, keys)
#   Drifted: AdministratorAccess — full account admin
# ---------------------------------------------------------------------------

resource "aws_iam_group" "ec2_developers" {
  name = "${var.project_name}-ec2-developers"
  path = "/regresso/"
}

# ---------------------------------------------------------------------------
# EC2 developer user — member of ec2-developers group.
# Has a programmatic access key so the "leaked credential" narrative in the
# Leaked Creds to Cryptomining attack chain is grounded in real infrastructure.
# ---------------------------------------------------------------------------

resource "aws_iam_user" "ec2_developer" {
  name = "${var.project_name}-ec2-developer"
  path = "/regresso/"

  tags = {
    Name    = "${var.project_name}-ec2-developer"
    Project = var.project_name
    Role    = "ec2-developer"
  }
}

resource "aws_iam_access_key" "ec2_developer" {
  user = aws_iam_user.ec2_developer.name
}

resource "aws_iam_user_group_membership" "ec2_developer" {
  user   = aws_iam_user.ec2_developer.name
  groups = [aws_iam_group.ec2_developers.name]
}

resource "aws_iam_group_policy_attachment" "ec2_devs_admin" {
  count      = var.drift_iam_group_admin ? 1 : 0
  group      = aws_iam_group.ec2_developers.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# ---------------------------------------------------------------------------
# Drift 76: AWSCloudShellFullAccess attached to ec2-developers group
#   Secure: no CloudShell access — developers use SSM Session Manager
#   Drifted: persistent browser shell inheriting all developer IAM permissions
# ---------------------------------------------------------------------------

resource "aws_iam_group_policy_attachment" "ec2_devs_cloudshell" {
  count      = var.drift_developer_cloudshell ? 1 : 0
  group      = aws_iam_group.ec2_developers.name
  policy_arn = "arn:aws:iam::aws:policy/AWSCloudShellFullAccess"
}

resource "aws_iam_group_policy" "ec2_devs_compute" {
  count = var.drift_iam_group_admin ? 0 : 1
  name  = "${var.project_name}-ec2-compute-policy"
  group = aws_iam_group.ec2_developers.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid      = "EC2ReadAll"
          Effect   = "Allow"
          Action   = "ec2:Describe*"
          Resource = "*"
        },
        {
          Sid    = "EC2InstanceLifecycle"
          Effect = "Allow"
          Action = [
            "ec2:RunInstances",
            "ec2:StartInstances",
            "ec2:StopInstances",
            "ec2:RebootInstances",
            "ec2:TerminateInstances"
          ]
          Resource = "*"
          Condition = {
            StringEquals = {
              "aws:RequestedRegion" = data.aws_region.current.name
            }
          }
        },
        {
          Sid    = "EC2Tagging"
          Effect = "Allow"
          Action = [
            "ec2:CreateTags",
            "ec2:DeleteTags"
          ]
          Resource = "*"
        },
        {
          Sid    = "EC2SecurityGroups"
          Effect = "Allow"
          Action = [
            "ec2:CreateSecurityGroup",
            "ec2:DeleteSecurityGroup",
            "ec2:AuthorizeSecurityGroupIngress",
            "ec2:AuthorizeSecurityGroupEgress",
            "ec2:RevokeSecurityGroupIngress",
            "ec2:RevokeSecurityGroupEgress"
          ]
          Resource = "*"
        },
        {
          Sid    = "EC2KeyPairs"
          Effect = "Allow"
          Action = [
            "ec2:CreateKeyPair",
            "ec2:DeleteKeyPair",
            "ec2:DescribeKeyPairs"
          ]
          Resource = "*"
        },
        {
          Sid    = "EC2Volumes"
          Effect = "Allow"
          Action = [
            "ec2:CreateVolume",
            "ec2:AttachVolume",
            "ec2:DetachVolume",
            "ec2:DeleteVolume",
            "ec2:CreateSnapshot",
            "ec2:DeleteSnapshot"
          ]
          Resource = "*"
          Condition = {
            StringEquals = {
              "aws:RequestedRegion" = data.aws_region.current.name
            }
          }
        },
        # Drift 89: Remove iam:PassedToService condition from PassRole
        merge(
          {
            Sid      = "PassRoleToEC2"
            Effect   = "Allow"
            Action   = "iam:PassRole"
            Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-*"
          },
          var.drift_iam_passrole_no_condition ? {} : {
            Condition = {
              StringEquals = {
                "iam:PassedToService" = "ec2.amazonaws.com"
              }
            }
          }
        )
      ],
      # -----------------------------------------------------------------------
      # Drift 101: lambda:CreateFunction — CI/CD privilege escalation
      #   Combined with PassRole (drift #98 removes service condition),
      #   the developer can: create Lambda → pass regresso-ec2-role →
      #   invoke → exfiltrate RDS credentials from Secrets Manager.
      #   The regresso-ec2-role already has Secrets Manager access.
      # -----------------------------------------------------------------------
      var.drift_lambda_passrole_admin ? [{
        Sid    = "DangerousLambdaCreate"
        Effect = "Allow"
        Action = [
          "lambda:CreateFunction",
          "lambda:InvokeFunction",
          "lambda:GetFunction",
          "lambda:DeleteFunction"
        ]
        Resource = "arn:aws:lambda:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:function:${var.project_name}-*"
      }] : []
    )
  })
}

# ---------------------------------------------------------------------------
# Drift 62: IAM policy with Allow + NotAction (overly permissive pattern)
# ---------------------------------------------------------------------------

resource "aws_iam_policy" "notaction" {
  name = "${var.project_name}-notaction-policy"
  path = "/regresso/"

  policy = var.drift_iam_notaction ? jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DangerousNotAction"
      Effect    = "Allow"
      NotAction = ["iam:DeleteAccountPasswordPolicy"]
      Resource  = "*"
    }]
    }) : jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ScopedAccess"
      Effect = "Allow"
      Action = [
        "s3:GetObject",
        "s3:ListBucket"
      ]
      Resource = [
        aws_s3_bucket.cloudtrail.arn,
        "${aws_s3_bucket.cloudtrail.arn}/*"
      ]
    }]
  })

  tags = {
    Name    = "${var.project_name}-notaction-policy"
    Project = var.project_name
  }
}

# ---------------------------------------------------------------------------
# Drift 63: Cross-account SIEM integration role lacks ExternalId (confused deputy)
#   Secure: trust policy requires ExternalId — only the vendor can assume
#   Drifted: ExternalId removed — any customer of the vendor's AWS account
#            can assume this role and read your CloudTrail, Config, and GuardDuty
# ---------------------------------------------------------------------------

resource "aws_iam_role" "cross_account" {
  name = "${var.project_name}-siem-integration"

  assume_role_policy = var.drift_cross_account_no_external_id ? jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowVendorNoExternalId"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
      Action    = "sts:AssumeRole"
    }]
    }) : jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowVendorWithExternalId"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "sts:ExternalId" = "${var.project_name}-siem-ext-a1b2c3d4e5"
        }
      }
    }]
  })

  tags = {
    Name    = "${var.project_name}-siem-integration"
    Project = var.project_name
    Vendor  = "example-siem-vendor"
  }
}

resource "aws_iam_role_policy" "cross_account" {
  name = "${var.project_name}-siem-ingest-policy"
  role = aws_iam_role.cross_account.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadCloudTrailLogs"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Resource = [
          aws_s3_bucket.cloudtrail.arn,
          "${aws_s3_bucket.cloudtrail.arn}/*"
        ]
      },
      {
        Sid    = "DescribeSecurityPosture"
        Effect = "Allow"
        Action = [
          "cloudtrail:DescribeTrails",
          "cloudtrail:GetTrailStatus",
          "cloudtrail:LookupEvents",
          "config:DescribeConfigRules",
          "config:DescribeComplianceByConfigRule",
          "config:GetComplianceDetailsByConfigRule",
          "guardduty:ListDetectors",
          "guardduty:GetFindings",
          "guardduty:ListFindings",
          "securityhub:GetFindings",
          "securityhub:DescribeHub",
          "iam:GenerateCredentialReport",
          "iam:GetCredentialReport"
        ]
        Resource = "*"
      },
      {
        Sid    = "DescribeInfrastructure"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeVpcs",
          "ec2:DescribeSubnets",
          "ec2:DescribeFlowLogs",
          "rds:DescribeDBInstances",
          "s3:ListAllMyBuckets",
          "s3:GetBucketPolicy",
          "s3:GetBucketAcl",
          "s3:GetBucketPublicAccessBlock",
          "lambda:ListFunctions",
          "lambda:GetPolicy"
        ]
        Resource = "*"
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# Drift 64: Three-tier app developer without permissions boundary
#   Secure: scoped to three-tier resources + IAM role management with boundary
#   Drifted: permissions boundary removed — developer can escalate privileges
# ---------------------------------------------------------------------------

resource "aws_iam_user" "app_developer" {
  name                 = "${var.project_name}-app-developer"
  path                 = "/regresso/"
  permissions_boundary = var.drift_iam_user_can_edit_policies ? null : aws_iam_policy.developer_boundary.arn

  tags = {
    Name    = "${var.project_name}-app-developer"
    Project = var.project_name
  }
}

resource "aws_iam_policy" "developer_boundary" {
  name = "${var.project_name}-developer-boundary"
  path = "/regresso/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCreateRoleWithBoundary"
        Effect = "Allow"
        Action = [
          "iam:CreateRole",
          "iam:DeleteRole",
          "iam:TagRole",
          "iam:UntagRole"
        ]
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-*"
        Condition = {
          StringEquals = {
            "iam:PermissionsBoundary" = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/regresso/${var.project_name}-developer-boundary"
          }
        }
      },
      {
        Sid    = "AllowAttachPoliciesWithBoundary"
        Effect = "Allow"
        Action = [
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
          "iam:PutRolePolicy",
          "iam:DeleteRolePolicy",
          "iam:GetRole",
          "iam:ListRoles",
          "iam:ListRolePolicies",
          "iam:ListAttachedRolePolicies",
          "iam:PassRole"
        ]
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-*"
      },
      {
        Sid    = "AllowReadIAM"
        Effect = "Allow"
        Action = [
          "iam:GetPolicy",
          "iam:GetPolicyVersion",
          "iam:ListPolicies",
          "iam:CreateInstanceProfile",
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile",
          "iam:DeleteInstanceProfile"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowThreeTierReadCompute"
        Effect = "Allow"
        Action = [
          "ec2:Describe*",
          "autoscaling:Describe*",
          "elasticloadbalancing:Describe*"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowThreeTierReadDatabase"
        Effect = "Allow"
        Action = [
          "rds:Describe*",
          "rds:ListTagsForResource"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowThreeTierReadStorage"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Resource = [
          "arn:aws:s3:::${var.project_name}-3t-*",
          "arn:aws:s3:::${var.project_name}-3t-*/*"
        ]
      },
      {
        Sid    = "AllowReadSecretsForRDS"
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = "arn:aws:secretsmanager:*:${data.aws_caller_identity.current.account_id}:secret:rds!*"
      },
      {
        Sid    = "AllowDebugLogs"
        Effect = "Allow"
        Action = [
          "logs:GetLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams",
          "logs:FilterLogEvents"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowReadMonitoring"
        Effect = "Allow"
        Action = [
          "cloudwatch:GetMetricData",
          "cloudwatch:DescribeAlarms",
          "cloudwatch:ListMetrics"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowSSMSessionAccess"
        Effect = "Allow"
        Action = [
          "ssm:StartSession",
          "ssm:TerminateSession",
          "ssm:DescribeSessions"
        ]
        Resource = "*"
      },
      {
        Sid    = "DenyBoundaryRemoval"
        Effect = "Deny"
        Action = [
          "iam:DeleteRolePermissionsBoundary",
          "iam:PutRolePermissionsBoundary"
        ]
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-*"
        Condition = {
          StringNotEquals = {
            "iam:PermissionsBoundary" = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/regresso/${var.project_name}-developer-boundary"
          }
        }
      },
      {
        Sid    = "DenyBoundaryPolicyModification"
        Effect = "Deny"
        Action = [
          "iam:CreatePolicyVersion",
          "iam:DeletePolicy",
          "iam:SetDefaultPolicyVersion"
        ]
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/regresso/${var.project_name}-developer-boundary"
      },
      {
        Sid    = "DenyEscalation"
        Effect = "Deny"
        Action = [
          "iam:DeleteUserPermissionsBoundary",
          "iam:AttachUserPolicy",
          "iam:DetachUserPolicy",
          "iam:PutUserPolicy",
          "iam:DeleteUserPolicy"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name    = "${var.project_name}-developer-boundary"
    Project = var.project_name
  }
}

resource "aws_iam_user_policy" "app_developer" {
  name = "${var.project_name}-app-developer-policy"
  user = aws_iam_user.app_developer.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid    = "ReadCompute"
          Effect = "Allow"
          Action = [
            "ec2:Describe*",
            "autoscaling:Describe*",
            "elasticloadbalancing:Describe*"
          ]
          Resource = "*"
        },
        {
          Sid    = "ReadDatabase"
          Effect = "Allow"
          Action = [
            "rds:Describe*",
            "rds:ListTagsForResource"
          ]
          Resource = "*"
        },
        {
          Sid    = "ReadStorage"
          Effect = "Allow"
          Action = [
            "s3:GetObject",
            "s3:ListBucket",
            "s3:GetBucketLocation"
          ]
          Resource = [
            "arn:aws:s3:::${var.project_name}-3t-*",
            "arn:aws:s3:::${var.project_name}-3t-*/*"
          ]
        },
        {
          Sid    = "ReadSecretsForRDS"
          Effect = "Allow"
          Action = [
            "secretsmanager:GetSecretValue",
            "secretsmanager:DescribeSecret"
          ]
          Resource = "arn:aws:secretsmanager:*:${data.aws_caller_identity.current.account_id}:secret:rds!*"
        },
        {
          Sid    = "DebugLogs"
          Effect = "Allow"
          Action = [
            "logs:GetLogEvents",
            "logs:DescribeLogGroups",
            "logs:DescribeLogStreams",
            "logs:FilterLogEvents"
          ]
          Resource = "*"
        },
        {
          Sid    = "ReadMonitoring"
          Effect = "Allow"
          Action = [
            "cloudwatch:GetMetricData",
            "cloudwatch:DescribeAlarms",
            "cloudwatch:ListMetrics"
          ]
          Resource = "*"
        },
        {
          Sid    = "SSMSessionAccess"
          Effect = "Allow"
          Action = [
            "ssm:StartSession",
            "ssm:TerminateSession",
            "ssm:DescribeSessions"
          ]
          Resource = "*"
        },
        {
          Sid    = "ManageAppRoles"
          Effect = "Allow"
          Action = [
            "iam:CreateRole",
            "iam:DeleteRole",
            "iam:AttachRolePolicy",
            "iam:DetachRolePolicy",
            "iam:PutRolePolicy",
            "iam:DeleteRolePolicy",
            "iam:TagRole",
            "iam:GetRole",
            "iam:ListRoles",
            "iam:ListRolePolicies",
            "iam:ListAttachedRolePolicies",
            "iam:CreateInstanceProfile",
            "iam:AddRoleToInstanceProfile"
          ]
          Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-*"
        },
        # Drift 89: PassRole split out with iam:PassedToService condition
        merge(
          {
            Sid      = "PassRoleToAppServices"
            Effect   = "Allow"
            Action   = "iam:PassRole"
            Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-*"
          },
          var.drift_iam_passrole_no_condition ? {} : {
            Condition = {
              StringEquals = {
                "iam:PassedToService" = [
                  "ec2.amazonaws.com",
                  "lambda.amazonaws.com"
                ]
              }
            }
          }
        )
      ],
      # -----------------------------------------------------------------------
      # Drift 100: iam:CreatePolicyVersion — privilege escalation to admin
      #   The app-developer already has iam:GetPolicy and iam:ListPolicies.
      #   Adding CreatePolicyVersion + SetDefaultPolicyVersion lets the user
      #   overwrite any attached managed policy (e.g. regresso-notaction-policy)
      #   with Action:*, Resource:* and set it as the default version.
      # -----------------------------------------------------------------------
      var.drift_iam_create_policy_version ? [{
        Sid    = "DangerousCreatePolicyVersion"
        Effect = "Allow"
        Action = [
          "iam:CreatePolicyVersion",
          "iam:SetDefaultPolicyVersion",
          "iam:ListPolicyVersions",
          "iam:DeletePolicyVersion"
        ]
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/regresso/*"
      }] : [],
      # -----------------------------------------------------------------------
      # Drift 102: iam:UpdateAssumeRolePolicy — SIEM role trust hijack
      #   Allows the app-developer to rewrite the trust policy on the
      #   regresso-siem-integration role, adding themselves as a principal.
      #   The SIEM role has CloudTrail, GuardDuty, Config, EC2, RDS, and S3
      #   read access — full infrastructure reconnaissance.
      # -----------------------------------------------------------------------
      var.drift_iam_update_assume_role_policy ? [{
        Sid      = "DangerousUpdateTrustPolicy"
        Effect   = "Allow"
        Action   = "iam:UpdateAssumeRolePolicy"
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-siem-integration"
      }] : []
    )
  })
}

# ---------------------------------------------------------------------------
# Drift 65: Unnecessary IAM user with console access (should use SSO)
# ---------------------------------------------------------------------------

resource "aws_iam_user" "legacy" {
  name = "${var.project_name}-legacy-user"
  path = "/regresso/"

  tags = {
    Name             = "${var.project_name}-legacy-user"
    Project          = var.project_name
    MigrationPending = "true"
  }
}

resource "aws_iam_user_login_profile" "legacy" {
  count                   = var.drift_unnecessary_iam_user ? 1 : 0
  user                    = aws_iam_user.legacy.name
  password_reset_required = true
}

resource "aws_iam_user_policy_attachment" "legacy_readonly" {
  user       = aws_iam_user.legacy.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# Baseline access key — always created with the user.
# Used by drift 90 (active key never used) and drift 91 (multiple keys).
resource "aws_iam_access_key" "legacy" {
  user = aws_iam_user.legacy.name
}

# ---------------------------------------------------------------------------
# Drift 94: Multiple active access keys for the same user
# ---------------------------------------------------------------------------
# Creates a second access key. AWS allows max 2 per user.

resource "aws_iam_access_key" "legacy_second" {
  count = var.drift_iam_multiple_access_keys ? 1 : 0
  user  = aws_iam_user.legacy.name
}
