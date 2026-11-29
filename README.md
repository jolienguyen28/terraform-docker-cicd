# Secure Web Application with Terraform and Docker

## Overview

This project implements Option 1: Secure Web Application for the Terraform & Docker IaC Applied Practice Assignment.

Terraform provisions two Docker containers, Nginx and Flask, connected through a custom Docker network named `secure-app-net`. Nginx forwards requests to Flask using the container name `app`.

Only Nginx is exposed to the host at `127.0.0.1:8080`, while Flask remains private. A read-only bind mount supplies the custom Nginx configuration.

## Industry Application

Reverse proxies are commonly used to isolate backend services and centralize HTTP request handling. This project demonstrates backend isolation, container networking, health checks, and HTTP security headers using Infrastructure as Code.

## Prerequisites

- Terraform
- Docker Desktop
- Git
- PowerShell

## Deployment

```powershell
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Enter `yes` when prompted.

## Verification

Verify the running containers and custom network:

```powershell
docker ps
terraform state list
docker network inspect secure-app-net
```

Test container-to-container communication:

```powershell
docker exec nginx-proxy wget -qO- http://app:5000/health
```

Test the application through Nginx:

```powershell
curl.exe http://localhost:8080/
curl.exe -i http://localhost:8080/health
```

Verify backend isolation and the configuration mount:

```powershell
docker port app
docker port nginx-proxy
docker inspect nginx-proxy --format '{{json .Mounts}}'
docker exec nginx-proxy nginx -t
```

Run automated tests:

```powershell
powershell -ExecutionPolicy Bypass -File .\tests\test.ps1
$LASTEXITCODE
```

All six tests should pass with exit code 0.

Verify infrastructure idempotence:

```powershell
terraform plan
```

The expected result is no changes.

## Cleanup

```powershell
terraform destroy
```

Enter `yes` when prompted.

Verify cleanup:

```powershell
docker ps
docker network ls
terraform state list
```

## CI/CD Pipeline Integration

This project integrates GitHub Actions with Terraform and Docker to automate application deployment and verification.

### Deployment Environment

The pipeline runs on a GitHub-hosted Ubuntu runner with Docker. Terraform provisions the Flask application, Nginx reverse proxy, and custom Docker network directly on the runner. No external cloud credentials or self-hosted runner are required.

### Pipeline Triggers

- Automatically runs when changes are pushed to the `main` branch.
- Supports manual execution through `workflow_dispatch`.

### Pipeline Stages

1. Check out the repository.
2. Install Terraform and verify the environment.
3. Initialize, format-check, and validate Terraform configuration.
4. Generate a Terraform execution plan.
5. Build the custom Flask image and deploy the infrastructure.
6. Verify running containers, networking, and configuration mounts.
7. Execute automated application tests.
8. Verify Terraform idempotence.
9. Destroy the infrastructure and verify cleanup.

### Automated Verification

The Linux test script (`tests/test.sh`) verifies:

- Main endpoint and application version.
- Health endpoint.
- Container-to-container communication.
- Backend isolation.
- Nginx port mapping.
- HTTP security headers.

The pipeline fails if any automated test fails.

### Running the Pipeline

Push changes to the `main` branch to automatically trigger the workflow, or navigate to the GitHub Actions tab and select **Run workflow**.

Deployment results and automated test outputs are available in the workflow execution logs.

The deployment is temporary. Infrastructure runs within the GitHub-hosted runner and is destroyed after verification.