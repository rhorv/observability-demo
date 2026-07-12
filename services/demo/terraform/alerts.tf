resource "grafana_rule_group" "workflow_alerts" {
  name             = "${var.service_metrics_name}-pipeline-sla-alerts"
  folder_uid       = grafana_folder.service_folder.uid
  interval_seconds = 30

  dynamic "rule" {
    for_each = var.workflow_targets
    content {
      name           = "SLA Breach: ${rule.value.start_event} ➔ ${rule.value.end_event}"
      condition      = "A"
      no_data_state  = "OK"
      exec_err_state = "Error"

      data {
        ref_id         = "A"
        datasource_uid = "loki-logs"
        relative_time_range {
          from = 300
          to   = 0
        }
        model = jsonencode({
          queryType  = "instant"
          datasource = "loki-logs"
          expr       = "sum by (data_id) (count_over_time({job=\"${var.log_monitor_job}\", event_type=\"${rule.value.start_event}\"} | json [5m])) unless sum by (data_id) (count_over_time({job=\"${var.log_monitor_job}\", event_type=\"${rule.value.end_event}\"} | json [5m]))"
        })
      }

      # FIX: Injected the specific step threshold window variable
      for = rule.value.alert_after

      annotations = {
        summary     = "Workflow stuck on ${var.display_service_name}: ID {{ $labels.data_id }}"
        description = "An operational unit with ID '{{ $labels.data_id }}' successfully cleared the '${rule.value.start_event}' milestone, but failed to trigger a corresponding '${rule.value.end_event}' event within the designated ${rule.value.alert_after} SLA window."
      }

      labels = {
        severity = "critical"
        service  = var.service_metrics_name
      }
    }
  }
}