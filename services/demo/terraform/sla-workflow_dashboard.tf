resource "grafana_dashboard" "pipeline_sla" {
  folder = grafana_folder.service_folder.uid
  config_json = jsonencode({
    id            = null
    uid           = "${var.service_metrics_name}-workflow-sla"
    title         = "Workflow SLA Analytics"
    tags          = ["kafka", "loki", "sla", var.service_metrics_name]
    schemaVersion = 38
    style         = "dark"
    timezone      = "browser"

    panels = [
      for idx, key in keys(var.workflow_targets) : {
        type       = "stat"
        # Dynamic Title generation matching step transitions
        title      = "Avg Latency: ${var.workflow_targets[key].start_event} ➔ ${var.workflow_targets[key].end_event}"
        # Math calculation handles positioning grids horizontally (width of 12 spans half the row screen width)
        gridPos    = { x = (idx % 2) * 12, y = floor(idx / 2) * 6, w = 12, h = 6 }
        datasource = "loki-logs"

        fieldConfig = {
          defaults = {
            unit = "ms"
            color = { mode = "thresholds" }
            thresholds = {
              mode = "absolute"
              steps = [
                { value = null, color = "green" },
                { value = var.workflow_targets[key].warn_ms, color = "semi-dark-orange" },
                { value = var.workflow_targets[key].crit_ms, color = "red" }
              ]
            }
          }
        }

        targets = [
          {
            datasource = "loki-logs"
            expr       = "{job=\"${var.log_monitor_job}\", event_type=\"${var.workflow_targets[key].start_event}\"}"
            refId      = "A"
          },
          {
            datasource = "loki-logs"
            expr       = "{job=\"${var.log_monitor_job}\", event_type=\"${var.workflow_targets[key].end_event}\"}"
            refId      = "B"
          }
        ]

        transformations = [
          {
            id = "extractFields"
            options = {
              source = "Line"
              format = "json"
              jsonFields = ["data.id"]
              jsonPaths = [
                {
                  path  = "data.id"
                  alias = "data_id"
                }
              ]
            }
          },
          {
            id = "joinByField"
            options = {
              byField = "data_id"
              mode    = "inner"
            }
          },
          {
            id = "convertFieldType"
            options = {
              fields = {
                "Time 1" = { destinationType = "number" }
                "Time 2" = { destinationType = "number" }
              }
              conversions = [
                {
                  targetField     = "Time 1"
                  destinationType = "number"
                },
                {
                  targetField     = "Time 2"
                  destinationType = "number"
                }
              ]
            }
          },
          {
            id = "calculateField"
            options = {
              alias = "latency"
              binary = {
                left     = "Time 2"
                operator = "-"
                right    = "Time 1"
              }
              mode = "binary"
            }
          },
          {
            id = "filterFieldsByName"
            options = {
              include = {
                names = ["latency"]
              }
            }
          }
        ]

        options = {
          reduceOptions = {
            calcs  = ["mean"]
            fields = ["latency"]
            values = false
          }
        }
      }
    ]
  })
}