# Create the actual Service Account visible in the UI
resource "grafana_service_account" "tf_sa" {
  name = "terraform-sa"
  role = "Admin"
}

# Generate a cryptographically secure token for it
resource "grafana_service_account_token" "tf_token" {
  name               = "obs-demo-service-token"
  service_account_id = grafana_service_account.tf_sa.id
}

# Output the token so you can pass it to your project stack
output "grafana_token" {
  value     = grafana_service_account_token.tf_token.key
  sensitive = true
}