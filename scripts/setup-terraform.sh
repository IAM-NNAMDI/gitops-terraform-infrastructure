#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

cd "$ROOT"

echo "================================================"
echo " GitOps Cloud Platform - Terraform Configuration"
echo "================================================"

for ENV in dev staging prod; do

    echo
    echo "===== CONFIGURING $ENV ENVIRONMENT ====="

    DIR="$ROOT/environments/$ENV"

    mkdir -p "$DIR"

    # Terraform and provider version constraints
    cat > "$DIR/versions.tf" <<'TFEOF'
terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
TFEOF

    # AWS provider configuration
    cat > "$DIR/providers.tf" <<'TFEOF'
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      Platform    = "GitOps"
    }
  }
}
TFEOF

    # Input variables
    cat > "$DIR/variables.tf" <<TFEOF
variable "aws_region" {
  description = "AWS region for infrastructure deployment"
  type        = string
  default     = "eu-west-2"
}

variable "project_name" {
  description = "Name of the GitOps platform"
  type        = string
  default     = "gitops-cloud-platform"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "$ENV"

  validation {
    condition = contains(
      ["dev", "staging", "prod"],
      var.environment
    )

    error_message = "Environment must be dev, staging or prod."
  }
}
TFEOF

    # Main infrastructure configuration
    cat > "$DIR/main.tf" <<'TFEOF'
# Infrastructure modules will be added in subsequent phases.

locals {
  name_prefix = "${var.project_name}-${var.environment}"
}
TFEOF

    # Terraform outputs
    cat > "$DIR/outputs.tf" <<'TFEOF'
output "project_name" {
  description = "GitOps platform name"
  value       = var.project_name
}

output "environment" {
  description = "Deployment environment"
  value       = var.environment
}

output "aws_region" {
  description = "Target AWS region"
  value       = var.aws_region
}

output "name_prefix" {
  description = "Infrastructure resource naming prefix"
  value       = local.name_prefix
}
TFEOF

    echo "Configuration files created for $ENV."

done

echo
echo "===== FORMATTING TERRAFORM FILES ====="

terraform fmt -recursive

echo
echo "===== INITIALISING AND VALIDATING ====="

# Reuse provider downloads across environments
export TF_PLUGIN_CACHE_DIR="$HOME/.terraform.d/plugin-cache"

mkdir -p "$TF_PLUGIN_CACHE_DIR"

for ENV in dev staging prod; do

    echo
    echo "----- $ENV -----"

    terraform -chdir="environments/$ENV" init \
        -backend=false \
        -input=false

    terraform -chdir="environments/$ENV" validate

done

echo
echo "===== TERRAFORM CONFIGURATION FILES ====="

find environments -maxdepth 2 \
    -type f -name "*.tf" | sort

echo
echo "================================================"
echo " Terraform configuration completed successfully"
echo " All three environments validated"
echo " No AWS infrastructure was provisioned"
echo "================================================"
