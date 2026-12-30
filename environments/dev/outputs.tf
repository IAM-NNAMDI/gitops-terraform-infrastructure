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
