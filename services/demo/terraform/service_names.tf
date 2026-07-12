variable "display_service_name" {
  type        = string
  description = "The human-readable name displayed across Grafana folders, dashboard headers, and UI panels"
  default     = "Observability Demo Service"
}

variable "service_metrics_name" {
  type        = string
  description = "The exact string label string found in Mimir/Prometheus data logs (e.g., job='obs-demo-service')"
  default     = "obs-demo-service"
}
