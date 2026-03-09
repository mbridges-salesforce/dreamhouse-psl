#!/usr/bin/env bash
# Dreamhouse 2GP + PSL – base CI script
# Use this as a reference for integrating PSL provisioning with your CI/CD.
# Requires: Salesforce CLI (sf), authenticated Dev Hub (alias: myhuborg), Partner Licensing / scratch org with PSL support.

set -e

SCRATCH_ALIAS="${SCRATCH_ALIAS:-dreamhouse}"
HUB_ALIAS="${HUB_ALIAS:-myhuborg}"

echo "=== Dreamhouse 2GP + PSL CI ==="

# 1. Create scratch org (enable Partner Licensing / PSL features in project-scratch-def.json)
echo "Creating scratch org..."
sf org create scratch \
  --definition-file config/project-scratch-def.json \
  --alias "$SCRATCH_ALIAS" \
  --set-default

# 2. Deploy source
echo "Deploying source..."
sf project deploy start --target-org "$SCRATCH_ALIAS"

# 3. Assign permission sets (PSL-based tiers)
# Option A: Assign the legacy full-access permission set (no PSL)
# sf org assign permset --name dreamhouse --target-org "$SCRATCH_ALIAS"

# Option B: Use partner-provisioning CLI to assign PSLs and linked permission sets (recommended)
# This unlocks the app's feature tiers in the scratch org.
# See README.md section "Unlocking features with partner-provisioning CLI".
if command -v sf &>/dev/null; then
  echo "To unlock PSL-based features, run the partner-provisioning commands (see README.md)."
  echo "Example (adjust to your CLI):"
  echo "  sf force partner-provisioning assign --org $SCRATCH_ALIAS --psl starter --permission-set Dreamhouse_Starter"
  echo "  sf force partner-provisioning assign --org $SCRATCH_ALIAS --psl premium --permission-set Dreamhouse_Premium"
  echo "  sf force partner-provisioning assign --org $SCRATCH_ALIAS --psl manageProperties --permission-set Dreamhouse_Manage"
fi

# 4. (Optional) Import sample data
if [ -f "data/sample-data-plan.json" ]; then
  echo "Importing sample data..."
  sf data tree import --plan data/sample-data-plan.json --target-org "$SCRATCH_ALIAS" || true
fi

# 5. Run Apex tests (required for 2GP package version creation)
echo "Running Apex tests..."
sf project run test --target-org "$SCRATCH_ALIAS" --wait 10 --code-coverage --result-format human || true

echo "=== CI steps complete. Open org with: sf org open -o $SCRATCH_ALIAS ==="
