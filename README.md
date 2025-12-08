# Particle41 DevOps Challenge Submission

## Overview
Deploys SimpleTimeService via Docker + EKS on AWS.

## Prerequisites
- Docker, Terraform ≥1.5, AWS CLI configured (`aws configure`).
- DockerHub account; replace image tags with yours.

## Task 1: Build & Run Locally
cd app
docker build -t simpletimeservice .
docker run -p 8080:8080 simpletimeservice
curl http://localhost:8080  # Expected: JSON response

## Task 2: Deploy Infra
cd ../terraform
terraform init
terraform plan  # Review
terraform apply  # Deploys; note ALB DNS in output
curl http://<ALB_DNS>/  # Expected: JSON with public IP

## Cleanup (Important!)
terraform destroy  # Removes all; confirm "yes"

## Notes
- No secrets committed.
- Image: YOURDOCKERHUBUSERNAME/simpletimeservice:latest
- Costs: Destroy immediately to avoid charges.
