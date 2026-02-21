# VPC
resource "google_compute_network" "main_vpc" {
  name                    = "event-processing-vpc"
  auto_create_subnetworks = false
}

# Subnet
resource "google_compute_subnetwork" "private_subnet" {
  name          = "private-subnet-services"
  ip_cidr_range = "10.10.10.0/24"
  region        = var.gcp_region
  network       = google_compute_network.main_vpc.id
}

# Serverless VPC Connector
resource "google_vpc_access_connector" "connector" {
  name          = "serverless-connector"
  region        = var.gcp_region
  network       = google_compute_network.main_vpc.name
  ip_cidr_range = "10.8.0.0/28"
}

# Firewall rule
resource "google_compute_firewall" "allow_postgres" {
  name    = "allow-internal-postgres"
  network = google_compute_network.main_vpc.name

  allow {
    protocol = "tcp"
    ports    = ["5432"]
  }

  source_ranges = [google_vpc_access_connector.connector.ip_cidr_range]
}

# Router + NAT
resource "google_compute_router" "router" {
  name    = "nat-router"
  network = google_compute_network.main_vpc.name
  region  = var.gcp_region
}

resource "google_compute_router_nat" "nat" {
  name                               = "nat-config"
  router                             = google_compute_router.router.name
  region                             = var.gcp_region
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
  nat_ip_allocate_option             = "AUTO_ONLY"
}

# Secret Manager
resource "google_secret_manager_secret" "db_password" {
  secret_id = "db-password"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "db_password_version" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = "StrongPassword123!"
}

# Service Account
resource "google_service_account" "function_sa" {
  account_id   = "event-function-sa"
  display_name = "Event Function SA"
}

# IAM Roles
resource "google_project_iam_member" "sa_pubsub" {
  project = var.gcp_project_id
  role    = "roles/pubsub.subscriber"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}

resource "google_project_iam_member" "sa_sql" {
  project = var.gcp_project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}

resource "google_secret_manager_secret_iam_member" "sa_secret" {
  secret_id = google_secret_manager_secret.db_password.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.function_sa.email}"
}

# Cloud SQL
resource "google_sql_database_instance" "db" {
  name             = "event-db-instance"
  database_version = "POSTGRES_13"
  region           = var.gcp_region

  settings {
    tier = "db-f1-micro"
    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.main_vpc.id
    }
  }

  deletion_protection = false
}

resource "google_sql_database" "events_db" {
  name     = var.db_name
  instance = google_sql_database_instance.db.name
}

resource "google_sql_user" "event_user" {
  name     = var.db_user
  instance = google_sql_database_instance.db.name
  password = "StrongPassword123!"
}

# Pub/Sub
resource "google_pubsub_topic" "topic" {
  name = "gcs-events"
}

# Bucket
resource "google_storage_bucket" "bucket" {
  name     = "${var.gcp_project_id}-secure-events"
  location = var.gcp_region

  uniform_bucket_level_access = true
}

resource "google_storage_notification" "notify" {
  bucket         = google_storage_bucket.bucket.name
  topic          = google_pubsub_topic.topic.id
  event_types    = ["OBJECT_FINALIZE"]
  payload_format = "JSON_API_V1"
}

# Cloud Function
resource "google_cloudfunctions_function" "function" {
  name        = "process-event-fn"
  runtime     = "python310"
  entry_point = "process_event"
  region      = var.gcp_region
  service_account_email = google_service_account.function_sa.email

  source_archive_bucket = google_storage_bucket.bucket.name
  source_archive_object = "function.zip"

  event_trigger {
    event_type = "google.pubsub.topic.publish"
    resource   = google_pubsub_topic.topic.name
  }

  vpc_connector = google_vpc_access_connector.connector.name

  environment_variables = {
    DB_HOST                 = google_sql_database_instance.db.private_ip_address
    DB_USER                 = var.db_user
    DB_NAME                 = var.db_name
    DB_PASSWORD_SECRET_NAME = google_secret_manager_secret.db_password.secret_id
    GCP_PROJECT             = var.gcp_project_id
  }
}

