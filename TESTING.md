# Testing Guide

## Quick Start Testing

### Step 1: Get Required Values

**IMPORTANT:** If Terraform outputs aren't working, get values from AWS Console (most reliable method):

#### Get Cognito User Pool ID and Client ID from AWS Console

1. Go to **AWS Console → Cognito → User pools**
2. Find your pool (name contains: `appsync-dashboard` and `user-pool`)
3. Click on it → Copy the **Pool ID** from the top (looks like: `ap-southeast-2_XXXXXXXXX`)
4. Click **"App integration"** tab → Scroll to **"App clients and analytics"**
5. Find: `appsync-dashboard-dev-appsync-client` → Click it
6. Copy the **Client ID** (looks like: `XXXXXXXXXXXXXXXXXXXXXXXXXX`)

#### Alternative: Get via AWS CLI

```bash
# Set your region
export AWS_DEFAULT_REGION=ap-southeast-2

# Get User Pool ID (find pool matching the pattern)
POOL_ID=$(aws cognito-idp list-user-pools --max-results 50 --region ap-southeast-2 --query "UserPools[?contains(Name, 'appsync-dashboard') && contains(Name, 'user-pool')].Id" --output text | head -1)

if [ -z "$POOL_ID" ]; then
  echo "ERROR: User Pool not found. Try listing all pools:"
  aws cognito-idp list-user-pools --max-results 50 --region ap-southeast-2 --query "UserPools[].{Name:Name, Id:Id}" --output table
  exit 1
fi

echo "User Pool ID: $POOL_ID"

# Get Client ID - list all clients first to verify
echo "Listing all clients in the pool:"
aws cognito-idp list-user-pool-clients --user-pool-id "$POOL_ID" --region ap-southeast-2 --query "UserPoolClients[].{ClientId:ClientId, ClientName:ClientName}" --output table

# Get Client ID matching the pattern
CLIENT_ID=$(aws cognito-idp list-user-pool-clients --user-pool-id "$POOL_ID" --region ap-southeast-2 --query "UserPoolClients[?contains(ClientName, 'appsync')].ClientId" --output text | head -1)

if [ -z "$CLIENT_ID" ]; then
  echo "ERROR: No client found matching 'appsync'. Check the table above and set CLIENT_ID manually."
  echo "Example: CLIENT_ID=\"your-client-id-from-table-above\""
  exit 1
fi

echo "✓ Found Client ID: $CLIENT_ID"
echo ""
echo "NOTE: If authentication fails with 'does not exist', the client may have been recreated."
echo "      Use the Client ID from the table above or get it from AWS Console."
```

#### Get GraphQL API Endpoint

**From AWS Console:**

1. Go to **AWS Console → AppSync**
2. Select your API: `appsync-dashboard-dev-api`
3. Click **Settings** → Copy the **GraphQL API endpoint** (URL)

**From Terraform (if available):**

```bash
terraform output graphql_api_endpoint
```

#### Test User Credentials

- **Username**: `test-user@example.com`
- **Temporary Password**: `TempPass123!` (you'll need to change this on first login)

### Step 2: Test via AppSync Console (Easiest)

1. **Get your API ID:**

   ```bash
   terraform output -json | jq -r '.graphql_api_endpoint.value' | sed 's|https://||' | sed 's|/graphql||'
   # Or from AWS Console: AppSync → Your API → Settings → API ID
   ```

2. **Navigate to AppSync Console:**
   - Go to: <https://console.aws.amazon.com/appsync/>
   - Select your API: `appsync-dashboard-dev-api`
   - Click **"Queries"** in the left sidebar

3. **Authenticate:**
   - Click **"Login with User Pools"** button
   - You'll need (get from AWS Console - see Step 1 for details):
     - **User Pool ID**: Copy from Cognito → User pools → Your pool → Pool ID
     - **Client ID**: Copy from Cognito → User pools → Your pool → App integration → App clients
     - **Username**: `test-user@example.com`
     - **Password**: First login requires password change from `TempPass123!` (use Step 3 to set permanent password first)

4. **First-Time Password Change:**
   - On first login, Cognito will require password change
   - Use AWS CLI to set permanent password (see Step 3 below)

### Step 3: Set Permanent Password (Required on First Use)

**IMPORTANT:** The test user has a temporary password that must be changed before use.

```bash
# Set your region
export AWS_DEFAULT_REGION=ap-southeast-2

# Get Client ID and User Pool ID (use the methods from Step 1)
# Option 1: Get via AWS CLI
POOL_ID=$(aws cognito-idp list-user-pools --max-results 50 --region ap-southeast-2 --query "UserPools[?contains(Name, 'appsync-dashboard') && contains(Name, 'user-pool')].Id" --output text | head -1)

if [ -z "$POOL_ID" ]; then
  echo "ERROR: User Pool not found. Get it from AWS Console."
  exit 1
fi

# List clients first
echo "Available clients:"
aws cognito-idp list-user-pool-clients --user-pool-id "$POOL_ID" --region ap-southeast-2 --query "UserPoolClients[].{ClientId:ClientId, ClientName:ClientName}" --output table

CLIENT_ID=$(aws cognito-idp list-user-pool-clients --user-pool-id "$POOL_ID" --region ap-southeast-2 --query "UserPoolClients[?contains(ClientName, 'appsync')].ClientId" --output text | head -1)

if [ -z "$CLIENT_ID" ]; then
  echo "ERROR: Client not found. Use a Client ID from the table above."
  exit 1
fi

# Verify client exists
if ! aws cognito-idp describe-user-pool-client --user-pool-id "$POOL_ID" --client-id "$CLIENT_ID" --region ap-southeast-2 > /dev/null 2>&1; then
  echo "ERROR: Client ID $CLIENT_ID doesn't exist. Use a Client ID from the table above."
  exit 1
fi

# Option 2: Or set manually (get from AWS Console - see Step 1)
# CLIENT_ID="your-actual-client-id-from-console"
# POOL_ID="your-actual-pool-id-from-console"

# Set variables
USERNAME="test-user@example.com"
TEMP_PASS="TempPass123!"
NEW_PASS="MyNewPass123!"  # Change this to your desired password (must meet password policy)

# Verify you have the Client ID
if [ -z "$CLIENT_ID" ] || [ -z "$POOL_ID" ]; then
  echo "ERROR: CLIENT_ID or POOL_ID is empty."
  echo "Copy values from the table above or get from AWS Console."
  exit 1
fi

echo "Using User Pool ID: $POOL_ID"
echo "Using Client ID: $CLIENT_ID"
echo ""

# Step 1: Initiate auth (will get NEW_PASSWORD_REQUIRED challenge)
echo "Step 1: Initiating auth..."
AUTH_RESPONSE=$(aws cognito-idp initiate-auth \
  --auth-flow USER_PASSWORD_AUTH \
  --client-id "$CLIENT_ID" \
  --auth-parameters USERNAME="$USERNAME",PASSWORD="$TEMP_PASS" \
  --output json 2>&1)

# Check if response is valid JSON (AWS CLI errors are plain text)
if ! echo "$AUTH_RESPONSE" | jq . > /dev/null 2>&1; then
  echo "ERROR: Authentication failed (AWS CLI error):"
  echo "$AUTH_RESPONSE"
  exit 1
fi

# Check for error fields in JSON response
if echo "$AUTH_RESPONSE" | jq -e '.__type // .Error // .error' > /dev/null 2>&1; then
  echo "ERROR: Authentication failed:"
  echo "$AUTH_RESPONSE" | jq .
  exit 1
fi

# Check if we got a challenge (NEW_PASSWORD_REQUIRED) or direct success
CHALLENGE=$(echo "$AUTH_RESPONSE" | jq -r '.ChallengeName // empty')
if [ -z "$CHALLENGE" ]; then
  # No challenge - check if auth succeeded directly (password already changed)
  if echo "$AUTH_RESPONSE" | jq -e '.AuthenticationResult' > /dev/null 2>&1; then
    echo "✓ Password already set. You can use the existing password."
    exit 0
  else
    echo "ERROR: Unexpected response format:"
    echo "$AUTH_RESPONSE" | jq .
    exit 1
  fi
fi

# Verify it's the expected challenge
if [ "$CHALLENGE" != "NEW_PASSWORD_REQUIRED" ]; then
  echo "ERROR: Unexpected challenge: $CHALLENGE"
  echo "$AUTH_RESPONSE" | jq .
  exit 1
fi

SESSION=$(echo "$AUTH_RESPONSE" | jq -r '.Session')
if [ -z "$SESSION" ] || [ "$SESSION" == "null" ]; then
  echo "ERROR: No session token received:"
  echo "$AUTH_RESPONSE" | jq .
  exit 1
fi

echo "✓ Got session token, proceeding to password change..."

# Step 2: Respond to challenge and set new password
echo "Step 2: Setting new password..."
RESULT=$(aws cognito-idp respond-to-auth-challenge \
  --client-id "$CLIENT_ID" \
  --challenge-name NEW_PASSWORD_REQUIRED \
  --session "$SESSION" \
  --challenge-responses USERNAME="$USERNAME",NEW_PASSWORD="$NEW_PASS" \
  --output json 2>&1)

# Check if response is valid JSON (AWS CLI errors are plain text)
if ! echo "$RESULT" | jq . > /dev/null 2>&1; then
  echo "ERROR: Password change failed (AWS CLI error):"
  echo "$RESULT"
  exit 1
fi

# Check for error fields in JSON response
if echo "$RESULT" | jq -e '.__type // .Error // .error' > /dev/null 2>&1; then
  echo "ERROR: Password change failed:"
  echo "$RESULT" | jq .
  exit 1
fi

# Verify success
if echo "$RESULT" | jq -e '.AuthenticationResult' > /dev/null 2>&1; then
  ACCESS_TOKEN=$(echo "$RESULT" | jq -r '.AuthenticationResult.AccessToken // empty')
  echo "✓ Password changed successfully!"
  echo "✓ You can now use the new password: $NEW_PASS"
  if [ -n "$ACCESS_TOKEN" ]; then
    echo "✓ Access token received (first 50 chars): ${ACCESS_TOKEN:0:50}..."
  fi
else
  echo "ERROR: Password change failed - no AuthenticationResult:"
  echo "$RESULT" | jq .
  exit 1
fi
```

### Step 4: Test Queries in AppSync Console

After authenticating, try these queries:

### Query 1: Get Device Dashboard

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

### Query 2: List Devices

```graphql
query ListDevices {
  listDevices(limit: 10) {
    items {
      deviceId
      name
      status
      location
    }
    nextToken
  }
}
```

### Query 3: Test with Different Device

```graphql
query GetDashboard2 {
  getDeviceDashboard(deviceId: "dev-002") {
    device {
      deviceId
      name
      status
    }
    latestTelemetry {
      timestamp
      battery
    }
    activeAlerts {
      type
      severity
      message
    }
  }
}
```

### Step 5: Test via CLI/curl

**Use the ready-made test script:**

The `test-api.sh` script automates the entire testing flow:

```bash
./test-api.sh
```

**What the script does:**

1. **Gets IDs automatically:**
   - Tries Terraform outputs first (most reliable)
   - Falls back to AWS CLI automatic detection
   - Prompts for manual input if needed

2. **Handles authentication:**
   - Tries permanent password first
   - Falls back to temporary password if needed
   - Automatically handles password change challenge
   - Shows clear error messages if authentication fails

3. **Tests GraphQL queries:**
   - Runs both test queries
   - Shows formatted responses
   - Continues even if queries have errors (for debugging)

**Customizing the script:**

Edit `test-api.sh` to change the password (line 73) or modify queries as needed.

**Manual testing (if you prefer):**

If you want to test manually, you can run individual commands:

```bash
# 1. Get IDs (from Step 1 or terraform output)
POOL_ID=$(terraform output -raw cognito_user_pool_id)
CLIENT_ID=$(terraform output -raw cognito_user_pool_client_id)

# 2. Authenticate
ACCESS_TOKEN=$(aws cognito-idp initiate-auth \
  --auth-flow USER_PASSWORD_AUTH \
  --client-id "$CLIENT_ID" \
  --auth-parameters USERNAME=test-user@example.com,PASSWORD=MyNewPass123! \
  --region ap-southeast-2 \
  --query 'AuthenticationResult.AccessToken' \
  --output text)

# 3. Test query
curl -X POST "$(terraform output -raw graphql_api_endpoint)" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -d '{"query": "query { getDeviceDashboard(deviceId: \"dev-001\") { device { name } } }"}' | jq .
```

### Step 6: Verify Cache Behavior

1. **Make the same query twice** and check response times in CloudWatch metrics
2. **Check AppSync Console → Metrics** for cache hit ratio
3. **Verify TTL**: Wait 5 minutes (default TTL) and query again - should be fresh data

### Step 7: Test Authentication (Unauthorized Access)

Try accessing protected fields without authentication:

```bash
# This should fail with Unauthorized
curl -X POST "$API_ENDPOINT" \
  -H "Content-Type: application/json" \
  -d '{
    "query": "query { getDeviceDashboard(deviceId: \"dev-001\") { device { name } latestTelemetry { timestamp } } }"
  }'
```

Should return error about missing authentication.

## Expected Results

### getDeviceDashboard for dev-001

- **device**: Should return device metadata (name: "Warehouse Sensor A1", etc.)
- **latestTelemetry**: Should return telemetry data with timestamp, metrics, battery, signal
- **activeAlerts**: Should return 2 alerts (alert-001 and alert-002) - NOT alert-003 (inactive)

### listDevices

- Should return array of all 7 devices
- Should include pagination token if more items available

### Cache Testing

- First request: Cache miss (reads from DynamoDB)
- Second request (within TTL): Cache hit (faster response)
- After TTL expires: Cache miss again

## Troubleshooting

### Issue: "User pool client does not exist" error

- **Symptom**: `list-user-pool-clients` shows a Client ID, but `initiate-auth` says it doesn't exist
- **Fix**:
  1. The Client ID from the list might be stale or incorrect
  2. **Best solution**: Get Client ID directly from AWS Console:
     - AWS Console → Cognito → User pools → Your pool → App integration → App clients
     - Copy the Client ID shown there
  3. Or use Terraform output: `terraform output -raw cognito_user_pool_client_id`
  4. Manually set: `CLIENT_ID="<actual-client-id-from-console>"` before running auth commands

### Issue: "User not found" or authentication errors

- **Fix**: Ensure you've changed the temporary password first (Step 3)
- Verify User Pool ID and Client ID are correct (get from AWS Console if in doubt)

### Issue: "Unauthorized" for telemetry/alerts

- **Fix**: Ensure you're using a valid Access Token from Cognito
- Check that the token hasn't expired (1 hour validity)

### Issue: "Device not found"

- **Check**: Verify seed data was created:

  ```bash
  aws dynamodb scan --table-name $(terraform state show aws_dynamodb_table.devices | grep "^name" | awk '{print $3}') --limit 5
  ```

### Issue: Empty activeAlerts array

- **Check**: Verify alerts GSI query is working:

  ```bash
  # Check if alerts exist
  aws dynamodb query \
    --table-name $(terraform state show aws_dynamodb_table.alerts | grep "^name" | awk '{print $3}') \
    --index-name activeIndex \
    --key-condition-expression "deviceId = :dev AND isActive = :active" \
    --expression-attribute-values '{":dev":{"S":"dev-001"},":active":{"S":"true"}}'
  ```

### Issue: Cache not working

- **Check**: Verify cache was created successfully
- Check AppSync Console → Caching settings
- Verify resolver has caching enabled with correct TTL

## Next Steps

1. Test all 7 devices: dev-001 through dev-007
2. Verify different device IDs return correct data
3. Test pagination with listDevices
4. Monitor CloudWatch logs for resolver execution
5. Check DynamoDB metrics for read patterns
6. Verify cache hit ratio improves over time
