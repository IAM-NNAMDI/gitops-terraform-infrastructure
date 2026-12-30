#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

REPO_URL="https://github.com/IAM-NNAMDI/gitops-terraform-infrastructure.git"

echo "================================================"
echo " GitOps Cloud Platform - Repository Publishing"
echo "================================================"

# Create initial README
if [[ ! -f README.md ]]; then

cat > README.md <<'MDEOF'
# GitOps Cloud Platform - Terraform Infrastructure

Modular AWS infrastructure automation for the GitOps Cloud Platform.

## Project Overview

This repository extends an existing Kubernetes GitOps platform
with automated cloud infrastructure provisioning using Terraform.

## Related Repositories

- [Application Repository](https://github.com/IAM-NNAMDI/gitops-flask-app)
- [GitOps Configuration](https://github.com/IAM-NNAMDI/gitops-k8s-config)

## Technology Stack

- AWS
- Terraform
- Ansible
- GitHub Actions
- Kubernetes
- Helm
- Argo CD
- Prometheus
- Grafana

## Target Region

AWS London (eu-west-2)

## Environment Strategy

- Development
- Staging
- Production

Each environment maintains independent Terraform configuration
and provider dependency locking.

## Planned Infrastructure

- Virtual Private Cloud
- Public and private subnets
- Internet gateways and route tables
- IAM roles and policies
- Kubernetes infrastructure
- Remote Terraform state
- Infrastructure monitoring
- Automated infrastructure CI/CD

## Security Practices

- No credentials stored in Git
- Terraform state excluded from version control
- Provider version constraints
- Dependency lock files
- Environment isolation
- Resource tagging
- Infrastructure validation before deployment

## Current Implementation Status

- Infrastructure architecture designed
- Terraform, AWS CLI and Ansible installed
- AWS connectivity validated
- Three Terraform environments initialised
- AWS provider configuration validated
- Cloud resource provisioning pending

## Project Objective

Build a reproducible cloud infrastructure foundation that
integrates with the existing GitOps application delivery platform.

MDEOF

fi

echo
echo "===== FORMATTING CONFIGURATION ====="

terraform fmt -recursive

echo
echo "===== VALIDATING ENVIRONMENTS ====="

for ENV in dev staging prod; do
    echo "Validating $ENV..."
    terraform -chdir="environments/$ENV" validate
done

echo
echo "===== CONFIGURING GIT ====="

if [[ ! -d .git ]]; then
    git init -b main
fi

if git remote get-url origin >/dev/null 2>&1; then
    git remote set-url origin "$REPO_URL"
else
    git remote add origin "$REPO_URL"
fi

echo
echo "===== STAGING PROJECT FILES ====="

git add .gitignore README.md scripts environments

echo
echo "===== FILES TO BE COMMITTED ====="

git diff --cached --stat

echo
echo "===== CHECKING FOR SENSITIVE FILES ====="

if git ls-files | grep -Ei \
'(^|/)(\.terraform/|\.aws/|credentials$|\.env($|\.)|.*\.tfstate($|\.)|.*\.tfvars($|\.)|.*\.tfplan$|.*\.pem$|.*\.key$)'; then

    echo "ERROR: Potentially sensitive files detected."
    echo "Review the staged files before publishing."
    exit 1

fi

echo "No prohibited filenames detected."

echo
echo "===== REVIEW BEFORE PUBLISHING ====="

git status --short

read -r -p "Have you reviewed the files for credentials? (yes/no): " CONFIRM

if [[ "$CONFIRM" != "yes" ]]; then
    echo "Publishing cancelled."
    exit 0
fi

echo
echo "===== CREATING COMMIT ====="

if ! git diff --cached --quiet; then
    git commit -m "feat: initialise modular AWS Terraform infrastructure"
else
    echo "No new changes to commit."
fi

echo
echo "===== PUSHING TO GITHUB ====="

git push -u origin main

echo
echo "================================================"
echo " Repository published successfully"
echo " $REPO_URL"
echo "================================================"
