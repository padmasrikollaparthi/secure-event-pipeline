# Secure Event-Driven Data Pipeline on GCP

## Overview
This project implements a **secure, serverless, event-driven data processing pipeline** on **Google Cloud Platform (GCP)**. The pipeline securely processes events from a Cloud Storage bucket using:

- **Pub/Sub** for messaging  
- **Cloud Functions (2nd gen)** for serverless event processing  
- **Cloud SQL (MySQL)** for storing processed data  
- **Terraform** for infrastructure provisioning  
- **Private VPC** for secure communication between services

---

## Architecture


Cloud Storage Bucket (uploads)
│
▼
Pub/Sub Topic (gcs-events)
│
▼
Cloud Function (process-event-fn)
│
▼
Cloud SQL (MySQL)


---

## Components & Tools Used

| Component                     | Purpose                                                      |
|--------------------------------|--------------------------------------------------------------|
| **GCP VPC & Subnets**         | Isolate network and enable secure private communication     |
| **Cloud Functions (2nd gen)** | Event-driven serverless compute                              |
| **Pub/Sub**                   | Messaging service for asynchronous event delivery           |
| **Cloud SQL (MySQL)**         | Managed relational database for storing processed data      |
| **Terraform**                 | Infrastructure-as-Code for reproducible deployments         |
| **Cloud Storage Bucket**      | Source of events                                            |
| **Cloud Shell**               | Development and deployment environment                      |

---

## Deployment Steps

### 1. Clone Repository
```bash
git clone https://github.com/padmasrikollaparthi/secure-event-pipeline.git
cd secure-event-pipeline
2. Initialize Terraform
terraform init
3. Apply Terraform
terraform apply

Type yes to approve the plan.

Creates:

Cloud SQL MySQL instance

Cloud Functions

Pub/Sub topics

VPC networking and subnets

Verify Deployed Cloud Functions

Run the following command to list all deployed functions in us-central1:

gcloud functions list --regions=us-central1

Example Output:

NAME               STATE   TRIGGER        REGION       ENVIRONMENT
process-event-fn   ACTIVE  topic:gcs-events  us-central1  2nd gen
processGcsEvent    FAILED  HTTP Trigger      us-central1  2nd gen

process-event-fn → ACTIVE, triggered by Pub/Sub topic gcs-events

processGcsEvent → FAILED, HTTP trigger

Testing the Pipeline

Upload a file to the configured Cloud Storage bucket.

Check Cloud Function logs to verify event processing:

gcloud functions logs read process-event-fn --region=us-central1

Verify that processed data is stored in Cloud SQL (MySQL).

Notes

Function Name Conflicts: If process-event-fn already exists:

gcloud functions delete process-event-fn --region=us-central1

Large Terraform Binaries: Files in .terraform/providers/ may exceed 50MB. Remove for submission if necessary.

Submission

GitHub Repository:
https://github.com/padmasrikollaparthi/secure-event-pipeline

Author

Padma Sri
