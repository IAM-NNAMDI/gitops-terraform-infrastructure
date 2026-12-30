output "vpc_id" {
  description = "Environment VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "Environment VPC CIDR"
  value       = module.vpc.vpc_cidr
}

output "public_subnet_ids" {
  description = "Environment public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Environment private subnet IDs"
  value       = module.vpc.private_subnet_ids
}
