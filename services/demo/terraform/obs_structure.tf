resource "grafana_folder" "service_folder" {
  title = "${var.display_service_name} Monitoring"
  uid   = "${var.service_metrics_name}-folder"
}
