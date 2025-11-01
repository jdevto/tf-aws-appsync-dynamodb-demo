# IAM Role for AppSync Logs
resource "aws_iam_role" "appsync_logs" {
  name = "${local.name_prefix}-appsync-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "appsync.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy" "appsync_logs" {
  name = "${local.name_prefix}-appsync-logs-policy"
  role = aws_iam_role.appsync_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${data.aws_region.current.region}:*:*"
      }
    ]
  })
}

# IAM Role for AppSync Data Sources
resource "aws_iam_role" "appsync_datasource" {
  name = "${local.name_prefix}-appsync-datasource-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "appsync.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

# IAM Policy for AppSync to access DynamoDB and KMS
resource "aws_iam_role_policy" "appsync_datasource" {
  name = "${local.name_prefix}-appsync-datasource-policy"
  role = aws_iam_role.appsync_datasource.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:Query",
          "dynamodb:Scan"
        ]
        Resource = [
          aws_dynamodb_table.devices.arn,
          aws_dynamodb_table.telemetry_latest.arn,
          aws_dynamodb_table.alerts.arn,
          "${aws_dynamodb_table.alerts.arn}/index/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt"
        ]
        Resource = [
          aws_kms_key.devices_table.arn,
          aws_kms_key.telemetry_table.arn,
          aws_kms_key.alerts_table.arn
        ]
      }
    ]
  })
}
