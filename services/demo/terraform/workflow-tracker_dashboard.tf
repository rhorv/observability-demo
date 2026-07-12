resource "grafana_dashboard" "workflow_by_id" {
  folder = grafana_folder.service_folder.uid
  config_json = jsonencode({
    id            = null
    uid           = "${var.service_metrics_name}-workflow-by-id"
    title         = "Media Workflow Tracker"
    tags          = ["kafka", "loki", "workflow"]
    schemaVersion = 38
    style         = "dark"
    timezone      = "browser"

    # 1. THE DROPDOWN/INPUT VARIABLE CONFIGURATION
    templating = {
      list = [
        {
          type        = "custom"
          name        = "id"
          label       = "Media ID"
          query       = "12345" # Default placeholder value when loading
          current     = { text = "12345", value = "12345" }
          skipUrlSync = false
          hide        = 0 # 0 means visible at the top of the dashboard
        }
      ]
    }

    panels = [
      {
        type       = "timeseries"
        title      = "Workflow Event Timeline for Media ID: $id"
        gridPos    = { x = 0, y = 0, w = 24, h = 12 }
        datasource = "loki-logs"

        options = {
          legend = {
            calcs       = ["last"]
            displayMode = "table"
            placement   = "bottom"
          }
        }

        fieldConfig = {
          defaults = {
            custom = {
              # Point styling makes it look like a sequential timeline rather than a continuous wave
              drawStyle         = "points"
              pointSize         = 12
              lineInterpolation = "linear"
            }
            unit = "short"
          }
        }

        targets = [
          {
            datasource = "loki-logs"
            # LogQL PIPELINE BREAKDOWN:
            # a) {job="...": Targets your CloudEvents stream
            # b) | json: Unpacks your JSON attributes into variables (creates data_id and event_type)
            # c) | data_id = "$id": Drops any log line that does not match the text box variable at the top
            expr         = "sum by (event_type) (count_over_time({job=\"cloudevents-monitor\"} | json | data_id = \"$id\" [$__auto]))"
            legendFormat = "{{event_type}}"
            refId        = "workflow_timeline"
          }
        ]
      }
    ]
  })
}

