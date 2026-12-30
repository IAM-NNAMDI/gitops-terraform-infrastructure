#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "================================================"
echo " GitOps Cloud Platform - AWS Networking Setup"
echo "================================================"

mkdir -p modules/vpc

echo "===== CREATING VPC MODULE ====="

cat > modules/vpc/versions.tf <<'TFEOF'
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

cat > modules/vpc/variables.tf <<'TFEOF'
variable "name" {
  description = "Name prefix for networking resources"
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the VPC"
  type        = string
}

variable "availability_zones" {
  description = "Availability zones for subnet placement"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDR blocks"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDR blocks"
  type        = list(string)
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
TFEOF

cat > modules/vpc/main.tf <<'TFEOF'
# Virtual Private Cloud

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.tags, {
    Name = var.name
  })
}

# Internet Gateway

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.tags, {
    Name = "${var.name}-igw"
  })
}

# Public Subnets

resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = merge(var.tags, {
    Name                     = "${var.name}-public-${count.index + 1}"
    Tier                     = "Public"
    "kubernetes.io/role/elb" = "1"
  })
}

# Private Subnets

resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = merge(var.tags, {
    Name                              = "${var.name}-private-${count.index + 1}"
    Tier                              = "Private"
    "kubernetes.io/role/internal-elb" = "1"
  })
}

# Public Route Table

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.tags, {
    Name = "${var.name}-public-rt"
  })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Private Route Table
# No NAT gateway or external internet route at this stage.

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.tags, {
    Name = "${var.name}-private-rt"
  })
}

resource "aws_route_table_association" "private" {
  count = length(aws_subnet.private)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
TFEOF

cat > modules/vpc/outputs.tf <<'TFEOF'
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "internet_gateway_id" {
  description = "ID of the internet gateway"
  value       = aws_internet_gateway.main.id
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "ID of the private route table"
  value       = aws_route_table.private.id
}
TFEOF

echo
echo "===== CONFIGURING ENVIRONMENTS ====="

for ENV in dev staging prod; do

    case "$ENV" in
        dev)     NETWORK=20 ;;
        staging) NETWORK=30 ;;
        prod)    NETWORK=40 ;;
    esac

    DIR="$ROOT/environments/$ENV"

    mkdir -p "$DIR"

    cat > "$DIR/networking.tf" <<TFEOF
module "vpc" {
  source = "../../modules/vpc"

  name     = local.name_prefix
  vpc_cidr = "10.$NETWORK.0.0/16"

  availability_zones = [
    "eu-west-2a",
    "eu-west-2b"
  ]

  public_subnet_cidrs = [
    "10.$NETWORK.1.0/24",
    "10.$NETWORK.2.0/24"
  ]

  private_subnet_cidrs = [
    "10.$NETWORK.11.0/24",
    "10.$NETWORK.12.0/24"
  ]

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
TFEOF

    cat > "$DIR/networking-outputs.tf" <<'TFEOF'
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
TFEOF

    echo "$ENV networking configuration created."

done

echo
echo "===== FORMATTING TERRAFORM ====="

terraform fmt -recursive

echo
echo "===== INITIALISING AND VALIDATING ====="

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
echo "===== NETWORKING MODULE FILES ====="

find modules/vpc -type f | sort

echo
echo "================================================"
echo " Networking configuration completed"
echo " All three environments validated"
echo " No AWS resources were provisioned"
echo "================================================"
