# NebulaGraph Compute Engine Deployment
#
# Single-node deployment for development/small production.
# For high availability, consider GKE with NebulaGraph Operator.

# Service account for NebulaGraph VM
resource "google_service_account" "nebula" {
  account_id   = "rhizome-nebula-${var.environment}"
  display_name = "Rhizome NebulaGraph Service Account"
}

# Grant storage access for backups
resource "google_project_iam_member" "nebula_storage" {
  project = var.project_id
  role    = "roles/storage.objectAdmin"
  member  = "serviceAccount:${google_service_account.nebula.email}"
}

# Grant logging
resource "google_project_iam_member" "nebula_logs" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.nebula.email}"
}

# VPC Network
resource "google_compute_network" "rhizome" {
  name                    = var.network_name
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "rhizome" {
  name          = "${var.network_name}-subnet"
  ip_cidr_range = var.subnet_cidr
  region        = var.region
  network       = google_compute_network.rhizome.id
}

# Firewall - internal communication
resource "google_compute_firewall" "nebula_internal" {
  name    = "rhizome-nebula-internal"
  network = google_compute_network.rhizome.name

  allow {
    protocol = "tcp"
    ports    = ["9559", "9669", "9779", "19559", "19669", "19779"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = [var.subnet_cidr]
  target_tags   = ["nebula"]
}

# Firewall - graphd external access (restricted)
resource "google_compute_firewall" "nebula_graphd" {
  name    = "rhizome-nebula-graphd"
  network = google_compute_network.rhizome.name

  allow {
    protocol = "tcp"
    ports    = ["9669"]
  }

  source_ranges = var.allowed_ips
  target_tags   = ["nebula-graphd"]

  count = length(var.allowed_ips) > 0 ? 1 : 0
}

# Firewall - SSH via IAP
resource "google_compute_firewall" "iap_ssh" {
  name    = "rhizome-iap-ssh"
  network = google_compute_network.rhizome.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["35.235.240.0/20"]  # IAP range
  target_tags   = ["nebula"]
}

# NebulaGraph all-in-one VM
resource "google_compute_instance" "nebula" {
  name         = "rhizome-nebula-${var.environment}"
  machine_type = var.nebula_machine_type
  zone         = var.zone

  labels = local.common_labels

  tags = ["nebula", "nebula-graphd"]

  boot_disk {
    initialize_params {
      image = "cos-cloud/cos-stable"
      size  = var.nebula_disk_size_gb
      type  = "pd-ssd"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.rhizome.id

    # External IP for now - can be removed for internal-only
    access_config {
      network_tier = "PREMIUM"
    }
  }

  service_account {
    email  = google_service_account.nebula.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    gce-container-declaration = yamlencode({
      spec = {
        containers = [
          {
            name  = "nebula-metad"
            image = "vesoft/nebula-metad:${var.nebula_version}"
            command = [
              "--meta_server_addrs=127.0.0.1:9559",
              "--local_ip=127.0.0.1",
              "--port=9559",
              "--data_path=/data/meta",
              "--log_dir=/logs/meta",
            ]
            volumeMounts = [
              { name = "data", mountPath = "/data" },
              { name = "logs", mountPath = "/logs" },
            ]
          },
          {
            name  = "nebula-storaged"
            image = "vesoft/nebula-storaged:${var.nebula_version}"
            command = [
              "--meta_server_addrs=127.0.0.1:9559",
              "--local_ip=127.0.0.1",
              "--port=9779",
              "--data_path=/data/storage",
              "--log_dir=/logs/storage",
            ]
            volumeMounts = [
              { name = "data", mountPath = "/data" },
              { name = "logs", mountPath = "/logs" },
            ]
          },
          {
            name  = "nebula-graphd"
            image = "vesoft/nebula-graphd:${var.nebula_version}"
            command = [
              "--meta_server_addrs=127.0.0.1:9559",
              "--local_ip=0.0.0.0",
              "--port=9669",
              "--log_dir=/logs/graph",
            ]
            ports = [{ containerPort = 9669 }]
            volumeMounts = [
              { name = "logs", mountPath = "/logs" },
            ]
          },
        ]
        volumes = [
          { name = "data", hostPath = { path = "/mnt/stateful_partition/nebula/data" } },
          { name = "logs", hostPath = { path = "/mnt/stateful_partition/nebula/logs" } },
        ]
        restartPolicy = "Always"
      }
    })

    google-logging-enabled    = "true"
    google-monitoring-enabled = "true"
  }

  depends_on = [google_project_service.apis]
}

# Static internal IP for service discovery
resource "google_compute_address" "nebula_internal" {
  name         = "rhizome-nebula-internal"
  subnetwork   = google_compute_subnetwork.rhizome.id
  address_type = "INTERNAL"
  region       = var.region
}

# GCS bucket for backups
resource "google_storage_bucket" "nebula_backups" {
  name          = "${var.project_id}-rhizome-backups"
  location      = var.region
  force_destroy = false

  labels = local.common_labels

  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type = "Delete"
    }
  }
}
