variable "sli_targets" {
  type = map(object({
    path          = string
    warn_p95_ms   = number
    crit_p95_ms   = number
    warn_p99_ms   = number
    crit_p99_ms   = number
  }))
  default = {
    products = {
      path        = "/products"
      warn_p95_ms = 150
      crit_p95_ms = 300
      warn_p99_ms = 400
      crit_p99_ms = 800
    },
    root = {
      path        = "/"
      warn_p95_ms = 150
      crit_p95_ms = 300
      warn_p99_ms = 400
      crit_p99_ms = 800
    }
  }
}

variable "sla_targets" {
  type = map(object({
    path             = string
    latency_threshold_sec = number # e.g., 0.300 for 300ms (Prometheus buckets use seconds!)
    slo_latency_target    = number # e.g., 99.5 for 99.5%
    slo_avail_target      = number # e.g., 99.9 for 99.9%
  }))
  default = {
    products = {
      path                  = "/products"
      latency_threshold_sec = 0.250 # 300ms
      slo_latency_target    = 99.5  # 99.5% must be under 300ms
      slo_avail_target      = 80.0  # 99.9% must be successful
    },
    root = {
      path                  = "/"
      latency_threshold_sec = 0.100 # 100ms
      slo_latency_target    = 99.0  # 99% must be under 100ms
      slo_avail_target      = 99.9  # 99.9% must be successful
    }
  }
}

variable "time_windows" {
  type    = list(string)
  default = ["5m", "15m", "1h", "24h", "30d"]
}

variable "workflow_targets" {
  type = map(object({
    start_event  = string
    end_event    = string
    warn_ms      = number
    crit_ms      = number
    alert_after  = string
  }))
  default = {
    received_to_encoded = {
      start_event = "media_received.v1"
      end_event   = "media_encoded.v1"
      warn_ms     = 30000
      crit_ms     = 60000
      alert_after = "1m"
    },
    encoded_to_stored = {
      start_event = "media_encoded.v1"
      end_event   = "media_stored.v1"
      warn_ms     = 10000
      crit_ms     = 30000
      alert_after = "3m"
    }
  }
}

variable "log_monitor_job" {
  type    = string
  default = "cloudevents-monitor"
}

variable "correlation_id_path" {
  type        = string
  default     = "data.id"
  description = "The JSON path where the correlation ID is stored inside the cloud event"
}

variable "node_definitions" {
  type = map(string)
  default = {
    "Media Received"  = "media_received.v1"
    "Media Encoded"   = "media_encoded.v1"
    "Media Stamped"   = "media_stamped.v1"
    "Media Discarded" = "media_discarded.v1"
    "Media Stored"    = "media_stored.v1"
  }
}


variable "workflows" {
  type = map(list(object({
    parent = string
    child  = string
  })))

  default = {
    "Media Processing Pipeline" = [
      { parent = "Media Received", child = "Media Encoded" },
      { parent = "Media Received", child = "Media Discarded" },
      { parent = "Media Encoded",  child = "Media Stamped" },
      { parent = "Media Encoded",  child = "Media Stored" },
      { parent = "Media Stamped",  child = "Media Stored" }
    ]
  }
}

