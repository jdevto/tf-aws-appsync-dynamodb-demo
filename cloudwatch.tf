# CloudWatch Log Group for AppSync
resource "aws_cloudwatch_log_group" "appsync" {
  name              = "/aws/appsync/apis/${aws_appsync_graphql_api.main.id}"
  retention_in_days = 1

  lifecycle {
    prevent_destroy = false
  }

  tags = local.common_tags
}
