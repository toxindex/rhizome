# Rhizome Infrastructure
# Central NebulaGraph knowledge graph for toxicology evidence

terraform {
  required_version = ">= 1.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }

  # Uncomment to use GCS backend for state
  # backend "gcs" {
  #   bucket = "toxindex-terraform-state"
  #   prefix = "rhizome"
  # }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# Enable required APIs
resource "google_project_service" "apis" {
  for_each = toset([
    "compute.googleapis.com",
    "container.googleapis.com",
    "storage.googleapis.com",
    "secretmanager.googleapis.com",
  ])

  service            = each.value
  disable_on_destroy = false
}

# Common labels for all resources
locals {
  common_labels = {
    repo        = "rhizome"
    managed_by  = "terraform"
    environment = var.environment
    project     = "toxindex"
    team        = "insilica"
  }
}
