terraform {
  required_providers {
    grafana = {
      source  = "grafana/grafana"
      # Upgraded to v4 to support the latest dashboard schema definitions
      version = "~> 4.0"
    }
  }
}

provider "grafana" {
  url  = "http://localhost:3000"
  # Swapped out the variable for your pre-seeded provisioning token
  auth = file("${path.module}/../../../data/obs-demo-service-sa.token")
}
