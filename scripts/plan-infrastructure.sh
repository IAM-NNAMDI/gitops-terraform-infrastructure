#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

export AWS_PAGER=""
export TF_IN_AUTOMATION=true

echo "================================================"
echo " GitOps Cloud Platform - Infrastructure Planning"
echo "================================================"

# Protect saved Terraform plans
umask 077

mkdir -p "$ROOT/plans"

# Exclude generated plans from Git
if ! grep -Fxq '/plans/' .gitignore; then
    printf '\n# Generated infrastructure plans\n/plans/\n' \
        >> .gitignore
fi

echo
echo "===== FORMATTING VALIDATION ====="

terraform fmt -check -recursive

for ENV in dev staging prod; do

    echo
    echo "================================================"
    echo " PLANNING: $ENV"
    echo "================================================"

    terraform -chdir="environments/$ENV" validate

    terraform -chdir="environments/$ENV" plan \
        -input=false \
        -no-color \
        -out="$ROOT/plans/$ENV.tfplan"

    terraform -chdir="environments/$ENV" show \
        -json "$ROOT/plans/$ENV.tfplan" \
        > "$ROOT/plans/$ENV.json"

done

echo
echo "===== CONSOLIDATED INFRASTRUCTURE SUMMARY ====="

python3 - <<'PYEOF'
import json
from pathlib import Path
from collections import Counter

total_create = 0
total_update = 0
total_delete = 0

for env in ["dev", "staging", "prod"]:

    data = json.loads(
        Path(f"plans/{env}.json").read_text()
    )

    resources = Counter()
    actions = Counter()

    for resource in data.get("resource_changes", []):

        if resource.get("mode") != "managed":
            continue

        changes = resource["change"]["actions"]

        for action in changes:
            actions[action] += 1

        if "create" in changes:
            resources[resource["type"]] += 1

    print(f"\nEnvironment: {env.upper()}")
    print("-" * 45)

    for name, count in sorted(resources.items()):
        print(f"{name:<35} {count:>3}")

    print("-" * 45)
    print(f"Resources to create: {actions['create']}")
    print(f"Resources to update: {actions['update']}")
    print(f"Resources to delete: {actions['delete']}")

    total_create += actions["create"]
    total_update += actions["update"]
    total_delete += actions["delete"]

print("\n" + "=" * 45)
print("TOTAL ACROSS ALL ENVIRONMENTS")
print("=" * 45)
print(f"Create: {total_create}")
print(f"Update: {total_update}")
print(f"Delete: {total_delete}")
PYEOF

echo
echo "===== SAVED EXECUTION PLANS ====="

ls -lh plans/

echo
echo "================================================"
echo " Infrastructure planning completed successfully"
echo " No Terraform apply was executed"
echo " No AWS infrastructure was provisioned"
echo "================================================"
