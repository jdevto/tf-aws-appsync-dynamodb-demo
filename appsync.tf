# AppSync GraphQL API
resource "aws_appsync_graphql_api" "main" {
  name                = "${local.name_prefix}-api"
  authentication_type = "AMAZON_COGNITO_USER_POOLS"
  schema              = file("${path.module}/schema.graphql")

  user_pool_config {
    user_pool_id   = aws_cognito_user_pool.main.id
    aws_region     = data.aws_region.current.region
    default_action = "ALLOW"
  }

  log_config {
    cloudwatch_logs_role_arn = aws_iam_role.appsync_logs.arn
    field_log_level          = var.appsync_log_level
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-api"
  })
}

# Data Source: Devices Table
resource "aws_appsync_datasource" "devices" {
  api_id           = aws_appsync_graphql_api.main.id
  name             = "devices"
  service_role_arn = aws_iam_role.appsync_datasource.arn
  type             = "AMAZON_DYNAMODB"

  dynamodb_config {
    table_name = aws_dynamodb_table.devices.name
    region     = data.aws_region.current.region
  }
}

# Data Source: TelemetryLatest Table
resource "aws_appsync_datasource" "telemetry_latest" {
  api_id           = aws_appsync_graphql_api.main.id
  name             = "telemetryLatest"
  service_role_arn = aws_iam_role.appsync_datasource.arn
  type             = "AMAZON_DYNAMODB"

  dynamodb_config {
    table_name = aws_dynamodb_table.telemetry_latest.name
    region     = data.aws_region.current.region
  }
}

# Data Source: Alerts Table
resource "aws_appsync_datasource" "alerts" {
  api_id           = aws_appsync_graphql_api.main.id
  name             = "alerts"
  service_role_arn = aws_iam_role.appsync_datasource.arn
  type             = "AMAZON_DYNAMODB"

  dynamodb_config {
    table_name = aws_dynamodb_table.alerts.name
    region     = data.aws_region.current.region
  }
}

# Pipeline Resolver Functions
# Function 1: Get Device
resource "aws_appsync_function" "get_device" {
  api_id                    = aws_appsync_graphql_api.main.id
  data_source               = aws_appsync_datasource.devices.name
  name                      = "getDevice"
  request_mapping_template  = file("${path.module}/resolvers/get-device.vtl")
  response_mapping_template = file("${path.module}/resolvers/get-device-response.vtl")
}

# Function 2: Get Telemetry
resource "aws_appsync_function" "get_telemetry" {
  api_id                    = aws_appsync_graphql_api.main.id
  data_source               = aws_appsync_datasource.telemetry_latest.name
  name                      = "getTelemetry"
  request_mapping_template  = file("${path.module}/resolvers/get-telemetry.vtl")
  response_mapping_template = file("${path.module}/resolvers/get-telemetry-response.vtl")
}

# Function 3: Get Alerts
resource "aws_appsync_function" "get_alerts" {
  api_id                    = aws_appsync_graphql_api.main.id
  data_source               = aws_appsync_datasource.alerts.name
  name                      = "getAlerts"
  request_mapping_template  = file("${path.module}/resolvers/get-alerts.vtl")
  response_mapping_template = file("${path.module}/resolvers/get-alerts-response.vtl")
}

# Pipeline Resolver: getDeviceDashboard
resource "aws_appsync_resolver" "get_device_dashboard" {
  api_id            = aws_appsync_graphql_api.main.id
  field             = "getDeviceDashboard"
  type              = "Query"
  kind              = "PIPELINE"
  request_template  = file("${path.module}/resolvers/pipeline-before.vtl")
  response_template = file("${path.module}/resolvers/pipeline-after.vtl")

  pipeline_config {
    functions = [
      aws_appsync_function.get_device.function_id,
      aws_appsync_function.get_telemetry.function_id,
      aws_appsync_function.get_alerts.function_id
    ]
  }

  caching_config {
    caching_keys = [
      "$context.arguments.deviceId"
    ]
    ttl = var.cache_ttl
  }
}

# Direct Resolver: listDevices
resource "aws_appsync_resolver" "list_devices" {
  api_id            = aws_appsync_graphql_api.main.id
  field             = "listDevices"
  type              = "Query"
  kind              = "UNIT"
  data_source       = aws_appsync_datasource.devices.name
  request_template  = file("${path.module}/resolvers/list-devices.vtl")
  response_template = file("${path.module}/resolvers/list-devices-response.vtl")
}
