variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP Region"
  type        = string
  default     = "us-central1"
}

variable "db_user" {
  default = "event_user"
}

variable "db_name" {
  default = "events_db"
}

