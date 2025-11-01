# KMS Keys for table encryption
resource "aws_kms_key" "devices_table" {
  description             = "KMS key for Devices table encryption"
  deletion_window_in_days = var.kms_key_deletion_window
  enable_key_rotation     = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-devices-kms"
  })
}

resource "aws_kms_alias" "devices_table" {
  name          = "alias/${local.name_prefix}-devices"
  target_key_id = aws_kms_key.devices_table.key_id
}

resource "aws_kms_key" "telemetry_table" {
  description             = "KMS key for TelemetryLatest table encryption"
  deletion_window_in_days = var.kms_key_deletion_window
  enable_key_rotation     = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-telemetry-kms"
  })
}

resource "aws_kms_alias" "telemetry_table" {
  name          = "alias/${local.name_prefix}-telemetry"
  target_key_id = aws_kms_key.telemetry_table.key_id
}

resource "aws_kms_key" "alerts_table" {
  description             = "KMS key for Alerts table encryption"
  deletion_window_in_days = var.kms_key_deletion_window
  enable_key_rotation     = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-alerts-kms"
  })
}

resource "aws_kms_alias" "alerts_table" {
  name          = "alias/${local.name_prefix}-alerts"
  target_key_id = aws_kms_key.alerts_table.key_id
}

# Devices Table
resource "aws_dynamodb_table" "devices" {
  name                        = "${local.name_prefix}-devices"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "deviceId"
  deletion_protection_enabled = false

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.devices_table.arn
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "deviceId"
    type = "S"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-devices"
  })
}

# TelemetryLatest Table
resource "aws_dynamodb_table" "telemetry_latest" {
  name                        = "${local.name_prefix}-telemetry-latest"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "deviceId"
  deletion_protection_enabled = false

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.telemetry_table.arn
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "deviceId"
    type = "S"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-telemetry-latest"
  })
}

# Alerts Table
resource "aws_dynamodb_table" "alerts" {
  name                        = "${local.name_prefix}-alerts"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "deviceId"
  range_key                   = "alertId"
  deletion_protection_enabled = false

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.alerts_table.arn
  }

  point_in_time_recovery {
    enabled = true
  }

  attribute {
    name = "deviceId"
    type = "S"
  }

  attribute {
    name = "alertId"
    type = "S"
  }

  attribute {
    name = "isActive"
    type = "S"
  }

  global_secondary_index {
    name            = "activeIndex"
    hash_key        = "deviceId"
    range_key       = "isActive"
    projection_type = "ALL"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-alerts"
  })
}
