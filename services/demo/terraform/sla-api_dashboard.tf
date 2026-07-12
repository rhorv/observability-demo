resource "grafana_dashboard" "sli_metrics" {
  folder = grafana_folder.service_folder.uid

  config_json = jsonencode({
    id            = null
    uid           = "${var.service_metrics_name}-api-sli"
    title         = "API Endpoints SLI Matrix (${length(var.sli_targets)} Endpoints)"
    tags          = ["sla", "infrastructure-as-code", var.service_metrics_name]
    schemaVersion = 38
    style         = "dark"
    timezone      = "browser"

    panels = flatten([
      for endpoint_idx, endpoint_key in keys(var.sli_targets) : concat(
        # HEADING ROW: Swapped out for your central display and metric parameters
        [{
          type      = "row"
          title     = "Profile: ${var.display_service_name} -> ${var.sli_targets[endpoint_key].path}"
          collapsed = false
          gridPos   = { x = 0, y = endpoint_idx * 11, w = 24, h = 1 }
        }],
        # METRIC TILES: Loop across time windows
        flatten([
          for idx, window in var.time_windows : [
            # --- P99 Latency ---
            {
              type  = "stat"
              title = "P99 (${window})"
              gridPos = { x = idx * 4, y = (endpoint_idx * 11) + 1, w = 4, h = 3 }
              datasource = { type = "prometheus", uid = "default" }
              fieldConfig = {
                defaults = {
                  unit = "ms"
                  thresholds = {
                    mode = "absolute"
                    steps = [
                      { value = null, color = "green" },
                      { value = var.sli_targets[endpoint_key].warn_p99_ms, color = "orange" },
                      { value = var.sli_targets[endpoint_key].crit_p99_ms, color = "red" }
                    ]
                  }
                }
              }
              targets = [{
                datasource = { type = "prometheus", uid = "default" }
                # FIX: Injected your global var.service_metrics_name here
                expr = "histogram_quantile(0.99, sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sli_targets[endpoint_key].path}\"}[${window}])) by (le)) * 1000"
                refId = "P99_${endpoint_key}_${window}"
              }]
            },
            # --- P95 Latency ---
            {
              type  = "stat"
              title = "P95 (${window})"
              gridPos = { x = idx * 4, y = (endpoint_idx * 11) + 4, w = 4, h = 3 }
              datasource = { type = "prometheus", uid = "default" }
              fieldConfig = {
                defaults = {
                  unit = "ms"
                  thresholds = {
                    mode = "absolute"
                    steps = [
                      { value = null, color = "green" },
                      { value = var.sli_targets[endpoint_key].warn_p95_ms, color = "orange" },
                      { value = var.sli_targets[endpoint_key].crit_p95_ms, color = "red" }
                    ]
                  }
                }
              }
              targets = [{
                datasource = { type = "prometheus", uid = "default" }
                # FIX: Injected your global var.service_metrics_name here
                expr = "histogram_quantile(0.95, sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sli_targets[endpoint_key].path}\"}[${window}])) by (le)) * 1000"
                refId = "P95_${endpoint_key}_${window}"
              }]
            },
            # --- Availability ---
            {
              type  = "stat"
              title = "Availability (${window})"
              gridPos = { x = idx * 4, y = (endpoint_idx * 11) + 7, w = 4, h = 3 }
              datasource = { type = "prometheus", uid = "default" }
              fieldConfig = {
                defaults = {
                  unit = "percent"
                  thresholds = {
                    mode = "absolute"
                    steps = [
                      { value = null, color = "red" },
                      { value = 95, color = "orange" },
                      { value = 99, color = "green" }
                    ]
                  }
                }
              }
              targets = [{
                datasource = { type = "prometheus", uid = "default" }
                # FIX: Injected your global var.service_metrics_name here
                expr       = "(sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sli_targets[endpoint_key].path}\", http_response_status_code!~\"5..\", le=\"10\"}[${window}])) / sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sli_targets[endpoint_key].path}\", le=\"+Inf\"}[${window}])) ) * 100"
                refId      = "Avail_${endpoint_key}_${window}"
              }]
            }
          ]
        ])
      )
    ])
  })
}


resource "grafana_dashboard" "sla_metrics" {
  folder = grafana_folder.service_folder.uid

  config_json = jsonencode({
    id            = null
    uid           = "${var.service_metrics_name}-api-sla"
    title         = "API Endpoints SLA Matrix & Error Budgets"
    tags          = ["sla", "slo", "error-budget", var.service_metrics_name]
    schemaVersion = 38
    style         = "dark"
    timezone      = "browser"

    panels = flatten([
      for endpoint_idx, endpoint_key in keys(var.sla_targets) : concat(
        # --- HEADING ROW ---
        [{
          type      = "row"
          title     = "Profile: ${var.display_service_name} -> ${var.sla_targets[endpoint_key].path} (SLO Target: Latency < ${var.sla_targets[endpoint_key].latency_threshold_sec * 1000}ms @ ${var.sla_targets[endpoint_key].slo_latency_target}%, Avail @ ${var.sla_targets[endpoint_key].slo_avail_target}%)"
          collapsed = false
          gridPos   = { x = 0, y = endpoint_idx * 16, w = 24, h = 1 }
        }],

        # --- LOOP TIME WINDOW COLUMNS ---
        flatten([
          for idx, window in var.time_windows : [

            # 1. LATENCY PERFORMANCE SLI (What % of traffic is meeting the target right now)
            {
              type  = "stat"
              title = "Latency SLI (${window})"
              gridPos = { x = idx * 4, y = (endpoint_idx * 16) + 1, w = 4, h = 2 }
              datasource = { type = "prometheus", uid = "default" }
              fieldConfig = {
                defaults = {
                  unit = "percent"
                  thresholds = {
                    mode = "absolute"
                    steps = [
                      { value = null, color = "red" },
                      { value = var.sla_targets[endpoint_key].slo_latency_target, color = "green" }
                    ]
                  }
                }
              }
              targets = [{
                datasource = { type = "prometheus", uid = "default" }
                # Finds what % of requests fall into the bucket lower than your threshold
                expr = "(sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sla_targets[endpoint_key].path}\", le=\"${var.sla_targets[endpoint_key].latency_threshold_sec}\"}[${window}])) / sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sla_targets[endpoint_key].path}\", le=\"+Inf\"}[${window}])) ) * 100"
                refId = "Lat_SLI_${endpoint_key}_${window}"
              }]
            },

            # 2. LATENCY REMAINING ERROR BUDGET
            {
              type  = "stat"
              title = "Lat. Budget Remaining (${window})"
              gridPos = { x = idx * 4, y = (endpoint_idx * 16) + 3, w = 4, h = 2 }
              datasource = { type = "prometheus", uid = "default" }
              fieldConfig = {
                defaults = {
                  unit = "percent"
                  thresholds = {
                    mode = "absolute"
                    steps = [
                      { value = null, color = "red" },     # Budget exhausted (< 0%)
                      { value = 0, color = "orange" },     # Budget burning low
                      { value = 20, color = "green" }      # Safe (> 20% budget remaining)
                    ]
                  }
                }
              }
              targets = [{
                datasource = { type = "prometheus", uid = "default" }
                # FIXED MATH: Raw decimal comparisons scaled up by 100 at the very end
                expr = "clamp_min(((((sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sla_targets[endpoint_key].path}\", le=\"${var.sla_targets[endpoint_key].latency_threshold_sec}\"}[${window}])) / sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sla_targets[endpoint_key].path}\", le=\"+Inf\"}[${window}])) * 100) - ${var.sla_targets[endpoint_key].slo_latency_target}) / (100 - ${var.sla_targets[endpoint_key].slo_latency_target})) * 100), 0)"
                refId = "Lat_Budget_${endpoint_key}_${window}"
              }]
            },

            # 3. AVAILABILITY SLI
            {
              type  = "stat"
              title = "Availability SLI (${window})"
              gridPos = { x = idx * 4, y = (endpoint_idx * 16) + 5, w = 4, h = 2 }
              datasource = { type = "prometheus", uid = "default" }
              fieldConfig = {
                defaults = {
                  unit = "percent"
                  thresholds = {
                    mode = "absolute"
                    steps = [
                      { value = null, color = "red" },
                      { value = var.sla_targets[endpoint_key].slo_avail_target, color = "green" }
                    ]
                  }
                }
              }
              targets = [{
                datasource = { type = "prometheus", uid = "default" }
                expr       = "(sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sla_targets[endpoint_key].path}\", http_response_status_code!~\"5..\", le=\"10\"}[${window}])) / sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sla_targets[endpoint_key].path}\", le=\"+Inf\"}[${window}])) ) * 100"
                refId      = "Avail_SLI_${endpoint_key}_${window}"
              }]
            },

# 4. AVAILABILITY REMAINING ERROR BUDGET
            {
              type  = "stat"
              title = "Avail. Budget Remaining (${window})"
              gridPos = { x = idx * 4, y = (endpoint_idx * 16) + 7, w = 4, h = 2 }
              datasource = { type = "prometheus", uid = "default" }
              fieldConfig = {
                defaults = {
                  unit = "percent"
                  # Since it's floored at 0, your thresholds will look beautiful
                  thresholds = {
                    mode = "absolute"
                    steps = [
                      { value = null, color = "red" },     # 0% Budget Left
                      { value = 20, color = "orange" },   # Low Budget Warning
                      { value = 50, color = "green" }     # Healthy Budget
                    ]
                  }
                }
              }
              targets = [{
                datasource = { type = "prometheus", uid = "default" }
                # CLAMP_MIN forces the minimum value to be 0% instead of dropping to negative numbers
                expr = "clamp_min(((((sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sla_targets[endpoint_key].path}\", http_response_status_code!~\"5..\", le=\"+Inf\"}[${window}])) / sum(rate(http_server_request_duration_seconds_bucket{job=\"${var.service_metrics_name}\", http_route=\"${var.sla_targets[endpoint_key].path}\", le=\"+Inf\"}[${window}])) * 100) - ${var.sla_targets[endpoint_key].slo_avail_target}) / (100 - ${var.sla_targets[endpoint_key].slo_avail_target})) * 100), 0)"
                refId      = "Avail_Budget_${endpoint_key}_${window}"
              }]
            }

          ]
        ])
      )
    ])
  })
}
