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

