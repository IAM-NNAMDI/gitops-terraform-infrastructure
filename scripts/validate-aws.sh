#!/usr/bin/env bash

set -euo pipefail

export AWS_PAGER=""
export AWS_DEFAULT_REGION="eu-west-2"

echo "================================================"
echo " GitOps Cloud Platform - AWS Validation"
echo "================================================"

echo
echo "===== AWS CLI VERSION ====="
aws --version

echo
echo "===== AUTHENTICATION VALIDATION ====="

if ! aws sts get-caller-identity >/dev/null; then
    echo "ERROR: AWS authentication failed."
    echo "Configure valid AWS credentials and retry."
    exit 1
fi

echo "AWS authentication successful."

echo
echo "===== AWS ACCOUNT IDENTITY ====="
aws sts get-caller-identity --output table

echo
echo "===== TARGET REGION ====="
echo "$AWS_DEFAULT_REGION"

echo
echo "===== AVAILABILITY ZONES ====="
aws ec2 describe-availability-zones \
    --region "$AWS_DEFAULT_REGION" \
    --filters Name=state,Values=available \
    --query 'AvailabilityZones[].{Zone:ZoneName,State:State}' \
    --output table

echo
echo "===== EXISTING VPCs ====="
aws ec2 describe-vpcs \
    --region "$AWS_DEFAULT_REGION" \
    --query 'Vpcs[].{VPC:VpcId,CIDR:CidrBlock,Default:IsDefault}' \
    --output table

echo
echo "===== EXISTING EC2 INSTANCES ====="
aws ec2 describe-instances \
    --region "$AWS_DEFAULT_REGION" \
    --query 'Reservations[].Instances[].{Instance:InstanceId,Type:InstanceType,State:State.Name}' \
    --output table

echo
echo "===== EXISTING S3 BUCKETS ====="
aws s3api list-buckets \
    --query 'Buckets[].Name' \
    --output table

echo
echo "================================================"
echo " AWS validation completed successfully"
echo " No infrastructure resources were created"
echo "================================================"
