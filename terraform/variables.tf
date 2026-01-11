# Rhizome Variables

variable "project_id" {
  description = "GCP project ID"
  type        = string
  default     = "toxindex"
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP zone"
  type        = string
  default     = "us-central1-a"
}

variable "environment" {
  description = "Environment name (prod, staging, dev)"
  type        = string
  default     = "prod"
}

# NebulaGraph configuration
variable "nebula_machine_type" {
  description = "Machine type for NebulaGraph nodes"
  type        = string
  default     = "e2-standard-4"  # 4 vCPU, 16GB RAM
}

variable "nebula_disk_size_gb" {
  description = "Disk size for NebulaGraph storage"
  type        = number
  default     = 100
}

variable "nebula_version" {
  description = "NebulaGraph version"
  type        = string
  default     = "v3.6.0"
}

# Network
variable "network_name" {
  description = "VPC network name"
  type        = string
  default     = "rhizome-network"
}

variable "subnet_cidr" {
  description = "Subnet CIDR range"
  type        = string
  default     = "10.10.0.0/24"
}

# Allowed IPs for graphd access
variable "allowed_ips" {
  description = "CIDR ranges allowed to access graphd"
  type        = list(string)
  default     = []  # Add your IPs here
}
