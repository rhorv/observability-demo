resource "grafana_dashboard" "service_health_dashboard" {
  folder = grafana_folder.service_folder.uid
  config_json = jsonencode({
    id            = null
    uid           = "${var.service_metrics_name}-service-status"
    title         = "Service Health Monitor"
    tags          = ["health", "actuator", "jvm"]
    schemaVersion = 38
    style         = "dark"
    timezone      = "browser"

    panels = [
      # 1. THE HEALTH STATUS TILE (From our previous fix)
      {
        type       = "stat"
        title      = "Application Operational Status"
        gridPos    = { x = 0, y = 0, w = 12, h = 6 }
        datasource = { type = "prometheus", uid = "default" }

        fieldConfig = {
          defaults = {
            mappings = [
              {
                type = "value"
                options = {
                  "1" = { text = "UP", color = "green" }
                  "0" = { text = "DOWN", color = "red" }
                }
              }
            ]
          }
        }

        targets = [
          {
            datasource = { type = "prometheus", uid = "default" }
            expr       = "up{job=\"integrations/blackbox/obs-demo-service-health\"}"
            refId      = "A"
          }
        ]

        transformations = [
          {
            id      = "seriesToRows"
            options = {}
          }
        ]

        options = {
          textMode  = "value"
          colorMode = "background"
          graphMode = "none"
          reduceOptions = {
            calcs  = ["lastNotNull"]
            fields = ["Value"]
            values = false
          }
        }
      },

      # 2. NEW: JVM CPU USAGE STAT PANEL
# JVM CPU USAGE STAT PANEL (FIXED)
      {
        type       = "stat"
        title      = "JVM Process CPU Usage"
        gridPos    = { x = 12, y = 0, w = 12, h = 6 }
        datasource = { type = "prometheus", uid = "default" }

        fieldConfig = {
          defaults = {
            unit = "percentunit" # Formats 0.05 as 5%, 0.84 as 84%
            min  = 0
            max  = 1
            color = { mode = "thresholds" }
            thresholds = {
              mode = "absolute"
              steps = [
                { value = null, color = "green" },
                { value = 0.70, color = "orange" },
                { value = 0.90, color = "red" },
              ]
            }
          }
        }

        targets = [
          {
            datasource = { type = "prometheus", uid = "default" }
            # Using your verified metric name and correct application job label
            expr       = "jvm_cpu_recent_utilization_ratio{job=\"obs-demo-service\"}"
            refId      = "A"
          }
        ]

        # FIX: Added the transformation to strip label headers and expose the clean number
        transformations = [
          {
            id      = "seriesToRows"
            options = {}
          }
        ]

        options = {
          textMode  = "value"
          colorMode = "value"
          graphMode = "area"
          reduceOptions = {
            calcs  = ["lastNotNull"]
            fields = ["Value"] # Now it matches perfectly!
            values = false
          }
        }
      },

      # 3. NEW: JVM MEMORY USAGE OVER TIME (TIME SERIES)
      {
        type       = "timeseries"
        title      = "JVM Memory Pool Allocation"
        gridPos    = { x = 0, y = 6, w = 24, h = 10 }
        datasource = { type = "prometheus", uid = "default" }

        fieldConfig = {
          defaults = {
            unit = "bytes" # Automatically converts bytes to MB/GB dynamically
            custom = {
              drawStyle         = "line"
              lineInterpolation = "smooth"
              fillOpacity       = 15
            }
          }
        }

        targets = [
          {
            datasource   = { type = "prometheus", uid = "default" }
            # Tracks total used memory vs total max memory limit available
            expr         = "jvm_memory_used_bytes{job=\"obs-demo-service\"}"
            legendFormat = "Used - {{area}}"
            refId        = "A"
          },
          {
            datasource   = { type = "prometheus", uid = "default" }
            expr         = "jvm_memory_max_bytes{job=\"integrations/blackbox/obs-demo-service-health\"}"
            legendFormat = "Max - {{area}}"
            refId        = "B"
          }
        ]

        options = {
          tooltip = { mode = "multi", sort = "desc" }
          legend  = { displayMode = "table", placement = "right", calcs = ["lastNotNull", "max"] }
        }
      }
    ]
  })
}