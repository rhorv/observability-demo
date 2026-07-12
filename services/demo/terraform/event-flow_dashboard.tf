resource "grafana_dashboard" "kafka_events_flow" {
  folder = grafana_folder.service_folder.uid
  config_json = jsonencode({
    id            = null
    uid           = "${var.service_metrics_name}-kafka-flow"
    title         = "Kafka CloudEvents Traffic Flow"
    tags          = ["kafka", "loki", "infrastructure-as-code"]
    schemaVersion = 38
    style         = "dark"
    timezone      = "browser"

    panels = [
      {
        type       = "timeseries"
        title      = "Event Volume Stream over Time (by CloudEvent Type)"
        gridPos    = { x = 0, y = 0, w = 24, h = 10 }
        # FIXED: Referencing your exact provisioned datasource name directly
        datasource = "loki-logs"

        options = {
          legend = {
            calcs       = ["count", "sum"]
            displayMode = "table"
            placement   = "bottom"
          }
        }

        fieldConfig = {
          defaults = {
            custom = {
              drawStyle  = "line"
              lineInterpolation = "smooth"
              lineWidth  = 2
              fillOpacity = 10
            }
            unit = "short"
          }
        }

        targets = [
          {
            # FIXED: Referencing your exact provisioned datasource name directly
            datasource = "loki-logs"
            # LogQL: Count the logs matching our job and group by the extracted type label
            expr = "sum by (event_type) (count_over_time({job=\"cloudevents-monitor\"}[$__auto]))"
            legendFormat = "{{event_type}}"
            refId      = "cloudevents_traffic"
          }
        ]
      }
    ]
  })
}