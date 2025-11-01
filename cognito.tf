# Cognito User Pool
resource "aws_cognito_user_pool" "main" {
  name = "${local.name_prefix}-user-pool"

  # Email configuration - auto-verify to avoid sending emails
  auto_verified_attributes = ["email"]

  email_configuration {
    email_sending_account = "COGNITO_DEFAULT"
  }

  # Admin create user config - suppress welcome emails
  admin_create_user_config {
    allow_admin_create_user_only = false
  }

  # Password policy
  password_policy {
    minimum_length    = 8
    require_lowercase = true
    require_numbers   = true
    require_symbols   = true
    require_uppercase = true
  }

  # MFA disabled to avoid SMS/email triggers
  mfa_configuration = "OFF"

  # Username attributes
  username_attributes = ["email"]

  # Account recovery - disable email-based recovery
  account_recovery_setting {
    recovery_mechanism {
      name     = "verified_email"
      priority = 1
    }
  }

  # Tags
  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-user-pool"
  })
}

# Cognito User Pool Client
resource "aws_cognito_user_pool_client" "appsync" {
  name         = "${local.name_prefix}-appsync-client"
  user_pool_id = aws_cognito_user_pool.main.id

  generate_secret = false

  explicit_auth_flows = [
    "ALLOW_USER_PASSWORD_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH",
    "ALLOW_USER_SRP_AUTH"
  ]

  prevent_user_existence_errors = "ENABLED"

  token_validity_units {
    access_token  = "hours"
    id_token      = "hours"
    refresh_token = "days"
  }

  access_token_validity  = 1
  id_token_validity      = 1
  refresh_token_validity = 30

  supported_identity_providers = ["COGNITO"]
}

# Test user (created without email trigger)
resource "aws_cognito_user" "test_user" {
  user_pool_id = aws_cognito_user_pool.main.id
  username     = "test-user@example.com"

  message_action = "SUPPRESS"

  attributes = {
    email          = "test-user@example.com"
    email_verified = "true"
  }

  desired_delivery_mediums = []

  temporary_password = "TempPass123!"
}
