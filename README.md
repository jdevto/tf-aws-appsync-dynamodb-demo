# AppSync DynamoDB Dashboard Demo

Terraform module for deploying an AWS AppSync GraphQL API with DynamoDB backend for device dashboard queries.

## Architecture

- **GraphQL API**: AppSync with Cognito User Pool authentication
- **Data Layer**: Three DynamoDB tables (Devices, TelemetryLatest, Alerts) with KMS encryption
- **Resolvers**: Pipeline resolver for `getDeviceDashboard` composing data from all tables
- **Caching**: AppSync API cache (1.6 GB) with per-resolver TTL

## Authentication

### Test User

A test user is automatically created with:

- **Username**: `test-user@example.com`
- **Temporary Password**: `TempPass123!`
- **Email**: Does NOT need to be a valid email address
  - Email verification is bypassed (`email_verified = "true"`)
  - Email sending is suppressed (`message_action = "SUPPRESS"`)
  - No emails will be sent, so any email format works for testing

### First-Time Login (Password Change Required)

When using a temporary password, Cognito requires you to set a permanent password on first login:

```bash
# Step 1: Initiate auth (will get a challenge to change password)
aws cognito-idp initiate-auth \
  --auth-flow USER_PASSWORD_AUTH \
  --client-id <COGNITO_CLIENT_ID> \
  --auth-parameters USERNAME=test-user@example.com,PASSWORD=TempPass123!

# Step 2: Respond to NEW_PASSWORD_REQUIRED challenge
aws cognito-idp respond-to-auth-challenge \
  --client-id <COGNITO_CLIENT_ID> \
  --challenge-name NEW_PASSWORD_REQUIRED \
  --session <SESSION_TOKEN_FROM_STEP_1> \
  --challenge-responses USERNAME=test-user@example.com,NEW_PASSWORD=<YourNewPassword123!>
```

After setting a permanent password, you can authenticate normally:

```bash
# Get access token for AppSync
aws cognito-idp initiate-auth \
  --auth-flow USER_PASSWORD_AUTH \
  --client-id <COGNITO_CLIENT_ID> \
  --auth-parameters USERNAME=test-user@example.com,PASSWORD=<YourNewPassword123!>
```

The response will include:

- `AccessToken` - Use this in AppSync requests as `Authorization: Bearer <token>`
- `IdToken` - Alternative token format
- `RefreshToken` - For refreshing tokens when expired

### Using with AppSync

1. Get your tokens using the AWS CLI or SDK (see above)
2. Use the `AccessToken` or `IdToken` in your GraphQL requests:

```bash
curl -X POST https://<API_ENDPOINT>/graphql \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <ACCESS_TOKEN>" \
  -d '{
    "query": "query { getDeviceDashboard(deviceId: \"dev-001\") { device { name } latestTelemetry { timestamp } activeAlerts { message } } }"
  }'
```

### AppSync Console Testing

1. Navigate to AppSync Console → Your API → Queries
2. Click "Login with User Pools"
3. Enter:
   - User Pool ID: (from terraform output `cognito_user_pool_id`)
   - Client ID: (from terraform output `cognito_user_pool_client_id`)
   - Username: `test-user@example.com`
   - Password: Your permanent password (after first-time change)

### Creating Additional Users

You can create additional users via Terraform:

```hcl
resource "aws_cognito_user" "admin_user" {
  user_pool_id = aws_cognito_user_pool.main.id
  username     = "admin@example.com"

  message_action = "SUPPRESS"

  attributes = {
    email          = "admin@example.com"
    email_verified = "true"
  }

  desired_delivery_mediums = []

  temporary_password = "TempAdminPass123!"
}
```

Or via AWS CLI after deployment:

```bash
aws cognito-idp admin-create-user \
  --user-pool-id <USER_POOL_ID> \
  --username admin@example.com \
  --user-attributes Name=email,Value=admin@example.com Name=email_verified,Value=true \
  --message-action SUPPRESS \
  --temporary-password TempAdminPass123!
```

## Deployment

```bash
terraform init
terraform plan
terraform apply
```

After deployment, get the important values:

```bash
terraform output
```

## Testing Queries

### Get Device Dashboard

```graphql
query GetDashboard {
  getDeviceDashboard(deviceId: "dev-001") {
    device {
      deviceId
      name
      model
      firmware
      location
      status
    }
    latestTelemetry {
      timestamp
      metrics
      battery
      signal
    }
    activeAlerts {
      alertId
      type
      severity
      message
      createdAt
    }
  }
}
```

### List Devices

```graphql
query ListDevices {
  listDevices(limit: 10) {
    items {
      deviceId
      name
      status
    }
    nextToken
  }
}
```

## Cleanup

All resources are configured for forced deletion:

```bash
terraform destroy
```

- DynamoDB tables: `deletion_protection_enabled = false`
- KMS keys: Will be scheduled for deletion (7-day window)
- All other resources: No deletion protection
