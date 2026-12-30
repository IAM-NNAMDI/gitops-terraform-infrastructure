#!/usr/bin/env bash

set -euo pipefail

trap 'echo "ERROR: Installation failed at line $LINENO"' ERR

export DEBIAN_FRONTEND=noninteractive

echo "================================================"
echo " GitOps Cloud Platform - Infrastructure Setup"
echo "================================================"

# Check root privileges
if [[ "$EUID" -ne 0 ]]; then
    echo "Please run this script as root."
    exit 1
fi

# Detect system architecture
ARCH=$(dpkg --print-architecture)

case "$ARCH" in
    amd64)
        AWS_ARCH="x86_64"
        ;;
    arm64)
        AWS_ARCH="aarch64"
        ;;
    *)
        echo "Unsupported architecture: $ARCH"
        exit 1
        ;;
esac

echo "System architecture: $ARCH"

# Install prerequisites
echo
echo "===== INSTALLING PREREQUISITES ====="

apt-get update

apt-get install -y \
    curl \
    wget \
    gpg \
    unzip \
    ca-certificates \
    git

# Install Terraform
echo
echo "===== INSTALLING TERRAFORM ====="

if command -v terraform >/dev/null 2>&1; then
    echo "Terraform already installed. Skipping."
else
    curl -fsSL https://apt.releases.hashicorp.com/gpg | \
        gpg --dearmor --yes \
        -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

    . /etc/os-release

    echo "deb [arch=$ARCH signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $VERSION_CODENAME main" \
        > /etc/apt/sources.list.d/hashicorp.list

    apt-get update
    apt-get install -y terraform

    echo "Terraform installation completed."
fi

# Install AWS CLI v2
echo
echo "===== INSTALLING AWS CLI V2 ====="

if command -v aws >/dev/null 2>&1; then
    if [[ "$(aws --version 2>&1)" == aws-cli/2.* ]]; then
        echo "AWS CLI v2 already installed. Skipping."
        INSTALL_AWS=false
    else
        INSTALL_AWS=true
    fi
else
    INSTALL_AWS=true
fi

if [[ "$INSTALL_AWS" == true ]]; then
    TEMP_DIR=$(mktemp -d)

    trap 'rm -rf "$TEMP_DIR"' EXIT

    curl -fL --retry 3 \
        "https://awscli.amazonaws.com/awscli-exe-linux-${AWS_ARCH}.zip" \
        -o "$TEMP_DIR/awscliv2.zip"

    unzip -q "$TEMP_DIR/awscliv2.zip" -d "$TEMP_DIR"

    "$TEMP_DIR/aws/install" --update

    rm -rf "$TEMP_DIR"
    trap - EXIT

    echo "AWS CLI installation completed."
fi

# Install Ansible
echo
echo "===== INSTALLING ANSIBLE ====="

if command -v ansible >/dev/null 2>&1; then
    echo "Ansible already installed. Skipping."
else
    apt-get install -y ansible-core

    echo "Ansible installation completed."
fi

# Refresh executable paths
hash -r

# Verify installations
echo
echo "================================================"
echo " INSTALLATION VERIFICATION"
echo "================================================"

echo
echo "===== TERRAFORM ====="
terraform version

echo
echo "===== AWS CLI ====="
aws --version

echo
echo "===== ANSIBLE ====="
ansible --version

echo
echo "===== GIT ====="
git --version

echo
echo "===== PROJECT DIRECTORY ====="
pwd

echo
echo "================================================"
echo " All required tools installed successfully"
echo " Infrastructure automation environment is ready"
echo "================================================"
