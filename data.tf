# Seed Data: Devices (7 devices)
resource "aws_dynamodb_table_item" "device_001" {
  table_name = aws_dynamodb_table.devices.name
  hash_key   = aws_dynamodb_table.devices.hash_key

  item = jsonencode({
    deviceId = { S = "dev-001" }
    name     = { S = "Warehouse Sensor A1" }
    model    = { S = "WS-2000" }
    firmware = { S = "v2.1.3" }
    location = { S = "Warehouse A, Zone 1" }
    status   = { S = "active" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "device_002" {
  table_name = aws_dynamodb_table.devices.name
  hash_key   = aws_dynamodb_table.devices.hash_key

  item = jsonencode({
    deviceId = { S = "dev-002" }
    name     = { S = "Office Temperature Monitor" }
    model    = { S = "OTM-300" }
    firmware = { S = "v1.8.2" }
    location = { S = "Main Office, Floor 3" }
    status   = { S = "active" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "device_003" {
  table_name = aws_dynamodb_table.devices.name
  hash_key   = aws_dynamodb_table.devices.hash_key

  item = jsonencode({
    deviceId = { S = "dev-003" }
    name     = { S = "Parking Lot Camera" }
    model    = { S = "PLC-5000" }
    firmware = { S = "v3.0.1" }
    location = { S = "Parking Lot North" }
    status   = { S = "active" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "device_004" {
  table_name = aws_dynamodb_table.devices.name
  hash_key   = aws_dynamodb_table.devices.hash_key

  item = jsonencode({
    deviceId = { S = "dev-004" }
    name     = { S = "Server Room Humidity Sensor" }
    model    = { S = "HRS-100" }
    firmware = { S = "v2.5.0" }
    location = { S = "Data Center, Rack 12" }
    status   = { S = "active" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "device_005" {
  table_name = aws_dynamodb_table.devices.name
  hash_key   = aws_dynamodb_table.devices.hash_key

  item = jsonencode({
    deviceId = { S = "dev-005" }
    name     = { S = "Factory Floor Monitor" }
    model    = { S = "FFM-400" }
    firmware = { S = "v1.9.5" }
    location = { S = "Factory Floor 2" }
    status   = { S = "maintenance" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "device_006" {
  table_name = aws_dynamodb_table.devices.name
  hash_key   = aws_dynamodb_table.devices.hash_key

  item = jsonencode({
    deviceId = { S = "dev-006" }
    name     = { S = "Outdoor Weather Station" }
    model    = { S = "OWS-600" }
    firmware = { S = "v2.3.1" }
    location = { S = "Building Roof, East Side" }
    status   = { S = "active" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "device_007" {
  table_name = aws_dynamodb_table.devices.name
  hash_key   = aws_dynamodb_table.devices.hash_key

  item = jsonencode({
    deviceId = { S = "dev-007" }
    name     = { S = "Entry Door Access Control" }
    model    = { S = "EDC-150" }
    firmware = { S = "v1.7.0" }
    location = { S = "Main Entrance" }
    status   = { S = "active" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

# Seed Data: Telemetry (one per device)
resource "aws_dynamodb_table_item" "telemetry_001" {
  table_name = aws_dynamodb_table.telemetry_latest.name
  hash_key   = aws_dynamodb_table.telemetry_latest.hash_key

  item = jsonencode({
    deviceId  = { S = "dev-001" }
    timestamp = { S = "2024-01-15T10:30:00Z" }
    metrics   = { M = { temperature = { N = "22.5" }, humidity = { N = "45.2" } } }
    battery   = { N = "85" }
    signal    = { N = "92" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "telemetry_002" {
  table_name = aws_dynamodb_table.telemetry_latest.name
  hash_key   = aws_dynamodb_table.telemetry_latest.hash_key

  item = jsonencode({
    deviceId  = { S = "dev-002" }
    timestamp = { S = "2024-01-15T10:31:00Z" }
    metrics   = { M = { temperature = { N = "21.8" } } }
    battery   = { N = "78" }
    signal    = { N = "88" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "telemetry_003" {
  table_name = aws_dynamodb_table.telemetry_latest.name
  hash_key   = aws_dynamodb_table.telemetry_latest.hash_key

  item = jsonencode({
    deviceId  = { S = "dev-003" }
    timestamp = { S = "2024-01-15T10:32:00Z" }
    metrics   = { M = { motion = { BOOL = true }, light = { N = "850" } } }
    battery   = { N = "95" }
    signal    = { N = "95" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "telemetry_004" {
  table_name = aws_dynamodb_table.telemetry_latest.name
  hash_key   = aws_dynamodb_table.telemetry_latest.hash_key

  item = jsonencode({
    deviceId  = { S = "dev-004" }
    timestamp = { S = "2024-01-15T10:33:00Z" }
    metrics   = { M = { humidity = { N = "35.0" }, temperature = { N = "18.5" } } }
    battery   = { N = "100" }
    signal    = { N = "90" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "telemetry_005" {
  table_name = aws_dynamodb_table.telemetry_latest.name
  hash_key   = aws_dynamodb_table.telemetry_latest.hash_key

  item = jsonencode({
    deviceId  = { S = "dev-005" }
    timestamp = { S = "2024-01-15T09:15:00Z" }
    metrics   = { M = { vibration = { N = "2.3" }, noise = { N = "45.2" } } }
    battery   = { N = "45" }
    signal    = { N = "72" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "telemetry_006" {
  table_name = aws_dynamodb_table.telemetry_latest.name
  hash_key   = aws_dynamodb_table.telemetry_latest.hash_key

  item = jsonencode({
    deviceId  = { S = "dev-006" }
    timestamp = { S = "2024-01-15T10:35:00Z" }
    metrics   = { M = { temperature = { N = "15.2" }, windSpeed = { N = "12.5" }, pressure = { N = "1013.25" } } }
    battery   = { N = "92" }
    signal    = { N = "85" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "telemetry_007" {
  table_name = aws_dynamodb_table.telemetry_latest.name
  hash_key   = aws_dynamodb_table.telemetry_latest.hash_key

  item = jsonencode({
    deviceId  = { S = "dev-007" }
    timestamp = { S = "2024-01-15T10:36:00Z" }
    metrics   = { M = { accessAttempts = { N = "127" }, lastAccess = { S = "2024-01-15T10:30:00Z" } } }
    battery   = { N = "88" }
    signal    = { N = "93" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

# Seed Data: Alerts (mix of active and inactive)
# Device 001: 2 active alerts, 1 inactive
resource "aws_dynamodb_table_item" "alert_001" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-001" }
    alertId   = { S = "alert-001" }
    type      = { S = "battery_low" }
    severity  = { S = "warning" }
    message   = { S = "Battery level below 90%" }
    createdAt = { S = "2024-01-15T09:00:00Z" }
    isActive  = { S = "true" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "alert_002" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-001" }
    alertId   = { S = "alert-002" }
    type      = { S = "signal_weak" }
    severity  = { S = "info" }
    message   = { S = "Signal strength below optimal" }
    createdAt = { S = "2024-01-15T10:00:00Z" }
    isActive  = { S = "true" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "alert_003" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-001" }
    alertId   = { S = "alert-003" }
    type      = { S = "connection_lost" }
    severity  = { S = "critical" }
    message   = { S = "Device connection restored" }
    createdAt = { S = "2024-01-14T15:00:00Z" }
    isActive  = { S = "false" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

# Device 002: 1 active alert
resource "aws_dynamodb_table_item" "alert_004" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-002" }
    alertId   = { S = "alert-004" }
    type      = { S = "firmware_update" }
    severity  = { S = "info" }
    message   = { S = "Firmware update available" }
    createdAt = { S = "2024-01-15T08:00:00Z" }
    isActive  = { S = "true" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

# Device 003: No active alerts (only inactive)
resource "aws_dynamodb_table_item" "alert_005" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-003" }
    alertId   = { S = "alert-005" }
    type      = { S = "motion_detected" }
    severity  = { S = "warning" }
    message   = { S = "Motion detection triggered" }
    createdAt = { S = "2024-01-14T20:00:00Z" }
    isActive  = { S = "false" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

# Device 004: 1 active critical alert
resource "aws_dynamodb_table_item" "alert_006" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-004" }
    alertId   = { S = "alert-006" }
    type      = { S = "temperature_high" }
    severity  = { S = "critical" }
    message   = { S = "Temperature exceeds safe threshold" }
    createdAt = { S = "2024-01-15T10:20:00Z" }
    isActive  = { S = "true" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

# Device 005: 1 active alert (maintenance mode)
resource "aws_dynamodb_table_item" "alert_007" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-005" }
    alertId   = { S = "alert-007" }
    type      = { S = "maintenance_mode" }
    severity  = { S = "info" }
    message   = { S = "Device in maintenance mode" }
    createdAt = { S = "2024-01-15T09:00:00Z" }
    isActive  = { S = "true" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

# Device 006: 2 active alerts
resource "aws_dynamodb_table_item" "alert_008" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-006" }
    alertId   = { S = "alert-008" }
    type      = { S = "weather_alert" }
    severity  = { S = "warning" }
    message   = { S = "High wind speed detected" }
    createdAt = { S = "2024-01-15T10:30:00Z" }
    isActive  = { S = "true" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}

resource "aws_dynamodb_table_item" "alert_009" {
  table_name = aws_dynamodb_table.alerts.name
  hash_key   = aws_dynamodb_table.alerts.hash_key
  range_key  = aws_dynamodb_table.alerts.range_key

  item = jsonencode({
    deviceId  = { S = "dev-006" }
    alertId   = { S = "alert-009" }
    type      = { S = "data_sync" }
    severity  = { S = "info" }
    message   = { S = "Data synchronization in progress" }
    createdAt = { S = "2024-01-15T10:35:00Z" }
    isActive  = { S = "true" }
  })

  lifecycle {
    ignore_changes = [item]
  }
}
