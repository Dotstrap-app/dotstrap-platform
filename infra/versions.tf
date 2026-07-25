# Path:    infra/versions.tf
# Purpose: Pin Terraform + provider versions (Principle 18).
# Owner:   PLT
# TODO(PLT): set exact provider versions in Phase 0.
terraform {
  required_version = ">= 1.7.0"
  required_providers {
    google = { source = "hashicorp/google", version = "~> 5.0" }
  }
}
