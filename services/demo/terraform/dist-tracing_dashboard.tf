resource "grafana_dashboard" "centralized_traces_dashboard" {
  folder = grafana_folder.service_folder.uid
  config_json = jsonencode({
    id            = null
    uid           = "${var.service_metrics_name}-dist-traces"
    title         = "Distributed Traces Explorer"
    tags          = ["tracing", "tempo", "infrastructure-as-code"]
    schemaVersion = 38
    style         = "dark"
    timezone      = "browser"

    panels = [
      # PANEL 1: Total Trace Volumes (No changes)
      {
        type  = "timeseries"
        title = "Trace Traffic & Latency Spikes for ${var.service_metrics_name}"
        gridPos = { x = 0, y = 0, w = 24, h = 6 }
        datasource = { type = "prometheus", uid = "default" }
        targets = [{
          datasource = { type = "prometheus", uid = "default" }
          expr  = "sum(rate(http_server_request_duration_seconds_count{job=\"${var.service_metrics_name}\"}[5m]))"
          refId = "trace_volume_rate"
        }]
      },

      # PANEL 2: Live Tracing Streams Table (No changes)
      {
        type       = "table"
        title      = "Live Tracing Streams for ${var.service_metrics_name}}"
        gridPos    = { x = 0, y = 6, w = 24, h = 14 }
        datasource = "Tempo"
        transformations = [
          {
            id = "sortBy"
            options = {
              fields = [
                {
                  name = "startTime"
                  desc = true
                }
              ]
            }
          }
        ]
        fieldConfig = {
          overrides = [
            {
              matcher = { id = "byName", options = "traceID" }
              properties = [
                {
                  id = "links"
                  value = [
                    {
                      title = "View Full Trace Waterfall"
                      url   = "/explore?left=%5B%22now-1h%22,%22now%22,%22Tempo%22,%7B%22query%22:%22$__value.raw%22%7D%5D"
                      targetBlank = true
                    }
                  ]
                }
              ]
            }
          ]
        }
        targets = [{
          datasource = "Tempo"
          query      = "{resource.service.name=\"${var.service_metrics_name}\"}"
          queryType  = "traceql"
          refId      = "tempo_stream"
        }]
      },

      # PANEL 3: NEW ADDITION - 5xx Error Traffic Only Graph
      {
        type  = "timeseries"
        title = "HTTP 5xx Error Traffic Patterns for ${var.service_metrics_name}"
        # Positioned directly below Panel 2 (y = 20)
        gridPos = { x = 0, y = 20, w = 24, h = 6 }
        datasource = { type = "prometheus", uid = "default" }

        # Setting the line color to bright red automatically via fieldConfig overrides
        fieldConfig = {
          defaults = {
            custom = {
              lineColor = "red"
            }
          }
        }
        targets = [{
          datasource = { type = "prometheus", uid = "default" }
          # Using regex status filter for HTTP status codes starting with 5 (e.g., 500, 503)
          expr  = "sum(rate(http_server_request_duration_seconds_count{job=\"${var.service_metrics_name}\", http_response_status_code=~\"5..\"}[5m]))"
          refId = "trace_5xx_volume_rate"
        }]
      },

      # PANEL 4: Isolated 5xx Error Streams Table
      {
        type       = "table"
        title      = "HTTP 5xx Error Traces Only for ${var.service_metrics_name}"
        # Shifted down to y = 26 to clear the new error graph
        gridPos    = { x = 0, y = 26, w = 24, h = 10 }
        datasource = "Tempo"
        transformations = [
          {
            id = "sortBy"
            options = {
              fields = [
                {
                  name = "startTime"
                  desc = true
                }
              ]
            }
          }
        ]
        fieldConfig = {
          overrides = [
            {
              matcher = { id = "byName", options = "traceID" }
              properties = [
                {
                  id = "links"
                  value = [
                    {
                      title = "View Full Fault Waterfall"
                      url   = "/explore?left=%5B%22now-1h%22,%22now%22,%22Tempo%22,%7B%22query%22:%22$__value.raw%22%7D%5D"
                      targetBlank = true
                    }
                  ]
                }
              ]
            }
          ]
        }
        targets = [{
          datasource = "Tempo"
          query      = "{resource.service.name=\"${var.service_metrics_name}\" && status = error}"
          queryType  = "traceql"
          refId      = "tempo_errors_only"
        }]
      }
    ]
  })
}
