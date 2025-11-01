#!/bin/bash
# Exit only on actual failures, we handle errors gracefully
set +e  # Don't exit on command failures, handle them manually

# Set your region
export AWS_DEFAULT_REGION=ap-southeast-2

# ============================================================================
# STEP 1: Get User Pool ID and Client ID
# ============================================================================
echo "=== Step 1: Getting Cognito IDs ==="

# Try to get from Terraform outputs first (most reliable)
POOL_ID=$(terraform output -raw cognito_user_pool_id 2>/dev/null || echo "")
CLIENT_ID=$(terraform output -raw cognito_user_pool_client_id 2>/dev/null || echo "")

# If Terraform outputs failed, try AWS CLI
if [ -z "$POOL_ID" ] || [ -z "$CLIENT_ID" ]; then
  echo "Terraform outputs not available, trying AWS CLI..."

  POOL_ID=$(aws cognito-idp list-user-pools --max-results 50 --region ap-southeast-2 \
    --query "UserPools[?contains(Name, 'appsync-dashboard') && contains(Name, 'user-pool')].Id" \
    --output text 2>/dev/null | head -1)

  if [ -z "$POOL_ID" ]; then
    echo ""
    echo "❌ ERROR: Could not find User Pool ID"
    echo "   Get it from: AWS Console → Cognito → User pools → Your pool → Pool ID"
    echo ""
    while [ -z "$POOL_ID" ]; do
      read -p "Enter User Pool ID manually (required): " POOL_ID
      if [ -z "$POOL_ID" ]; then
        echo "   Pool ID cannot be empty. Try again or press Ctrl+C to exit."
      fi
    done
  fi

  # List clients and get Client ID
  echo "Listing available clients..."
  aws cognito-idp list-user-pool-clients --user-pool-id "$POOL_ID" --region ap-southeast-2 \
    --query "UserPoolClients[].{ClientId:ClientId, ClientName:ClientName}" \
    --output table 2>/dev/null || echo "Could not list clients"

  CLIENT_ID=$(aws cognito-idp list-user-pool-clients --user-pool-id "$POOL_ID" --region ap-southeast-2 \
    --query "UserPoolClients[?contains(ClientName, 'appsync')].ClientId" \
    --output text 2>/dev/null | head -1)

  if [ -z "$CLIENT_ID" ]; then
    echo ""
    echo "❌ ERROR: Could not find Client ID"
    echo "   Get it from: AWS Console → Cognito → User pools → Your pool → App integration → App clients"
    echo "   Or copy from the table above"
    echo ""
    while [ -z "$CLIENT_ID" ]; do
      read -p "Enter Client ID manually (required): " CLIENT_ID
      if [ -z "$CLIENT_ID" ]; then
        echo "   Client ID cannot be empty. Try again or press Ctrl+C to exit."
      fi
    done
  fi
fi

echo "✓ User Pool ID: $POOL_ID"
echo "✓ Client ID: $CLIENT_ID"
echo ""

# ============================================================================
# STEP 2: Get Access Token (with automatic password handling)
# ============================================================================
echo "=== Step 2: Authenticating and getting access token ==="

USERNAME="test-user@example.com"
PERMANENT_PASSWORD="MyNewPass123!"  # Your permanent password (if already set)
TEMP_PASSWORD="TempPass123!"          # Initial temporary password

echo "Authenticating as: $USERNAME"

# Function to try authentication
try_auth() {
  local password=$1
  aws cognito-idp initiate-auth \
    --auth-flow USER_PASSWORD_AUTH \
    --client-id "$CLIENT_ID" \
    --auth-parameters USERNAME="$USERNAME",PASSWORD="$password" \
    --region ap-southeast-2 \
    --output json 2>&1
}

# Try permanent password first
echo "Trying permanent password..."
AUTH_RESPONSE=$(try_auth "$PERMANENT_PASSWORD")

# Check if response is valid JSON (AWS CLI errors are plain text)
IS_JSON=false
if echo "$AUTH_RESPONSE" | jq . > /dev/null 2>&1; then
  IS_JSON=true
fi

# If not JSON, it's a plain text error - might be wrong password
if [ "$IS_JSON" = false ]; then
  ERROR_TEXT="$AUTH_RESPONSE"

  # Check if it's "Incorrect username or password" - might need to try temp password or set password
  if echo "$ERROR_TEXT" | grep -qi "Incorrect username or password"; then
    echo "  Password incorrect, trying temporary password..."
    AUTH_RESPONSE=$(try_auth "$TEMP_PASSWORD")

    # Check if this response is JSON (challenge expected)
    if echo "$AUTH_RESPONSE" | jq . > /dev/null 2>&1; then
      IS_JSON=true
    else
      echo ""
      echo "❌ Both passwords failed. Error:"
      echo "$ERROR_TEXT"
      echo ""
      echo "💡 Solutions:"
      echo "   1. If you haven't set a permanent password yet, run Step 3 from TESTING.md"
      echo "   2. If you have set a password, edit this script and update PERMANENT_PASSWORD"
      echo "   3. Or manually set password using:"
      echo "      aws cognito-idp admin-set-user-password \\"
      echo "        --user-pool-id $POOL_ID \\"
      echo "        --username $USERNAME \\"
      echo "        --password 'YourPassword123!' \\"
      echo "        --permanent"
      exit 1
    fi
  else
    echo ""
    echo "❌ Authentication failed (AWS CLI error):"
    echo "$ERROR_TEXT"
    echo ""
    echo "Possible causes:"
    echo "  - Client ID is incorrect (verify in AWS Console)"
    echo "  - User doesn't exist"
    echo "  - AWS credentials not configured"
    exit 1
  fi
fi

# Now we have JSON response - check for errors
if echo "$AUTH_RESPONSE" | jq -e '.__type // .Error // .error' > /dev/null 2>&1; then
  ERROR_TYPE=$(echo "$AUTH_RESPONSE" | jq -r '.__type // .Error.Code // "UnknownError"')
  ERROR_MSG=$(echo "$AUTH_RESPONSE" | jq -r '.message // .Error.Message // "Unknown error"')

  echo ""
  echo "❌ Authentication failed: $ERROR_TYPE"
  echo "   $ERROR_MSG"
  echo ""

  # If it's NotAuthorizedException, provide helpful guidance
  if echo "$ERROR_TYPE" | grep -qi "NotAuthorized"; then
    echo "💡 Try:"
    echo "   1. Set permanent password using Step 3 from TESTING.md, OR"
    echo "   2. Edit this script and update PERMANENT_PASSWORD variable"
  fi
  exit 1
fi

# Check if we got authentication result (success!)
if echo "$AUTH_RESPONSE" | jq -e '.AuthenticationResult' > /dev/null 2>&1; then
  ACCESS_TOKEN=$(echo "$AUTH_RESPONSE" | jq -r '.AuthenticationResult.AccessToken // empty')
  if [ -z "$ACCESS_TOKEN" ] || [ "$ACCESS_TOKEN" == "null" ]; then
    echo "❌ No access token in response:"
    echo "$AUTH_RESPONSE" | jq .
    exit 1
  fi
  echo "✓ Authentication successful!"
  echo "✓ Access token received"

# Check for password change challenge
elif echo "$AUTH_RESPONSE" | jq -e '.ChallengeName' > /dev/null 2>&1; then
  CHALLENGE=$(echo "$AUTH_RESPONSE" | jq -r '.ChallengeName')
  SESSION=$(echo "$AUTH_RESPONSE" | jq -r '.Session // empty')

  if [ "$CHALLENGE" == "NEW_PASSWORD_REQUIRED" ] && [ -n "$SESSION" ]; then
    echo ""
    echo "⚠️  Password change required (first-time login detected)"
    echo "   Automatically setting permanent password..."

    # Set the permanent password
    NEW_PASS="$PERMANENT_PASSWORD"
    CHANGE_RESPONSE=$(aws cognito-idp respond-to-auth-challenge \
      --client-id "$CLIENT_ID" \
      --challenge-name NEW_PASSWORD_REQUIRED \
      --session "$SESSION" \
      --challenge-responses USERNAME="$USERNAME",NEW_PASSWORD="$NEW_PASS" \
      --region ap-southeast-2 \
      --output json 2>&1)

    # Check if password change succeeded
    if echo "$CHANGE_RESPONSE" | jq -e '.AuthenticationResult' > /dev/null 2>&1; then
      ACCESS_TOKEN=$(echo "$CHANGE_RESPONSE" | jq -r '.AuthenticationResult.AccessToken // empty')
      if [ -n "$ACCESS_TOKEN" ] && [ "$ACCESS_TOKEN" != "null" ]; then
        echo "✓ Password changed successfully!"
        echo "✓ Permanent password is now: $NEW_PASS"
        echo "✓ Access token received"
      else
        echo "❌ Password changed but no access token received"
        exit 1
      fi
    elif echo "$CHANGE_RESPONSE" | jq . > /dev/null 2>&1 && echo "$CHANGE_RESPONSE" | jq -e '.__type // .Error' > /dev/null 2>&1; then
      echo "❌ Password change failed:"
      echo "$CHANGE_RESPONSE" | jq .
      exit 1
    else
      echo "❌ Password change failed (error):"
      echo "$CHANGE_RESPONSE"
      exit 1
    fi
  else
    echo ""
    echo "❌ Unexpected challenge: $CHALLENGE"
    echo "   Response:"
    echo "$AUTH_RESPONSE" | jq .
    exit 1
  fi
else
  echo "❌ Authentication failed - unexpected response:"
  echo "$AUTH_RESPONSE" | jq .
  exit 1
fi

# ============================================================================
# STEP 3: Get API Endpoint
# ============================================================================
echo ""
echo "=== Step 3: Getting GraphQL API endpoint ==="

API_ENDPOINT=$(terraform output -raw graphql_api_endpoint 2>/dev/null || echo "")

if [ -z "$API_ENDPOINT" ]; then
  echo "Terraform output not available"
  echo "Get it from: AWS Console → AppSync → Your API → Settings → GraphQL API endpoint"
  echo ""
  while [ -z "$API_ENDPOINT" ]; do
    read -p "Enter GraphQL API endpoint URL (required): " API_ENDPOINT
    if [ -z "$API_ENDPOINT" ]; then
      echo "   API endpoint cannot be empty. Try again or press Ctrl+C to exit."
    fi
  done
fi

echo "✓ API Endpoint: $API_ENDPOINT"
echo ""

# ============================================================================
# STEP 4: Test GraphQL Queries
# ============================================================================
echo "=== Step 4: Testing GraphQL queries ==="
echo ""

# Test 1: Get Device Dashboard
echo "Query 1: getDeviceDashboard for dev-001"
echo "----------------------------------------"
RESPONSE=$(curl -s -X POST "$API_ENDPOINT" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -d '{
    "query": "query { getDeviceDashboard(deviceId: \"dev-001\") { device { deviceId name status } latestTelemetry { timestamp battery signal } activeAlerts { type severity message } } }"
  }')

echo "$RESPONSE" | jq .

# Check for GraphQL errors
if echo "$RESPONSE" | jq -e '.errors' > /dev/null 2>&1; then
  echo ""
  echo "⚠️  GraphQL errors detected (see above)"
else
  echo ""
  echo "✓ Query successful"
fi

echo ""
echo "Query 2: listDevices"
echo "----------------------------------------"
RESPONSE=$(curl -s -X POST "$API_ENDPOINT" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -d '{
    "query": "query { listDevices(limit: 5) { items { deviceId name status } nextToken } }"
  }')

echo "$RESPONSE" | jq .

if echo "$RESPONSE" | jq -e '.errors' > /dev/null 2>&1; then
  echo ""
  echo "⚠️  GraphQL errors detected (see above)"
else
  echo ""
  echo "✓ Query successful"
fi

echo ""
echo "=== Testing complete ==="
echo ""
echo "Variables are set for reuse:"
echo "  ACCESS_TOKEN=$ACCESS_TOKEN"
echo "  API_ENDPOINT=$API_ENDPOINT"
echo "  CLIENT_ID=$CLIENT_ID"
echo "  POOL_ID=$POOL_ID"
