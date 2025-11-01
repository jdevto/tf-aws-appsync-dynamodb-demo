output "graphql_api_endpoint" {
  description = "AppSync GraphQL API endpoint URL"
  value       = aws_appsync_graphql_api.main.uris.GRAPHQL
}

output "cognito_user_pool_id" {
  description = "Cognito User Pool ID"
  value       = aws_cognito_user_pool.main.id
}

output "cognito_user_pool_client_id" {
  description = "Cognito User Pool Client ID"
  value       = aws_cognito_user_pool_client.appsync.id
}

output "test_user_username" {
  description = "Test user username"
  value       = aws_cognito_user.test_user.username
  sensitive   = true
}

output "test_user_temp_password" {
  description = "Test user temporary password"
  value       = "TempPass123!"
  sensitive   = true
}
