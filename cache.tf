# AppSync API Cache
resource "aws_appsync_api_cache" "main" {
  api_id               = aws_appsync_graphql_api.main.id
  api_caching_behavior = "FULL_REQUEST_CACHING"
  type                 = var.cache_type
  ttl                  = var.cache_ttl
}
