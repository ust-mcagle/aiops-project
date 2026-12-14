#!/usr/bin/env bash
# Demo runner: every terminal command for the live demo, in order.
# Usage (from the repo root):
#   ./scripts/demo.sh build      # 1. deploy the two-tier site (about 10 min)
#   ./scripts/demo.sh check      # 2. wait until the site returns data
#   ./scripts/demo.sh loadtest   # 3. terminal 1: 4-minute load test
#   ./scripts/demo.sh aiops      # 4. terminal 2: run when the alarm shows ALARM
#   ./scripts/demo.sh destroy    # 5. after the demo: delete everything
# Needs: terraform, AWS CLI credentials, PowerShell 7 (pwsh), k6, curl.
# The DB password and alert email are typed at a prompt. Nothing secret is stored here.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF="$ROOT/terraform"
R="$ROOT/results"
mkdir -p "$R"
cd "$TF"

ask_vars() {
  if [ -z "${TF_VAR_db_password:-}" ]; then
    read -r -s -p "Choose a DB password: " TF_VAR_db_password; echo
    export TF_VAR_db_password
  fi
  if [ -z "${TF_VAR_alert_email:-}" ]; then
    read -r -p "Alert email: " TF_VAR_alert_email
    export TF_VAR_alert_email
  fi
  unset TF_VAR_repo_raw_base || true
}

case "${1:-}" in
  build)
    echo "== Tool versions"
    terraform version | head -1; aws --version; pwsh --version; k6 version
    ask_vars
    git -C "$ROOT" checkout main
    git -C "$ROOT" pull
    terraform init -input=false
    terraform apply -auto-approve 2>&1 | tail -8
    echo
    echo "Site: $(terraform output -raw site_url)"
    echo "Now open your email and click 'Confirm subscription' from AWS."
    echo "Then run: ./scripts/demo.sh check"
    ;;
  check)
    URL="$(terraform output -raw site_url)"
    echo "Waiting for $URL (the data load takes about 8 minutes)..."
    for i in $(seq 1 60); do
      if curl -s --max-time 10 "$URL/?q=file" | grep -q "20 result(s)"; then
        echo "READY: the site returns 20 result(s). Open $URL in the browser."
        exit 0
      fi
      sleep 15
    done
    echo "Not ready after 15 minutes. Check the web and DB servers in the AWS console."; exit 1
    ;;
  loadtest)
    echo "Starting 4-minute load test. The alarm shows ALARM after about 2:30 to 3:00."
    echo "At that moment, in a second terminal run: ./scripts/demo.sh aiops"
    SITE_URL="$(terraform output -raw site_url)" k6 run ../loadtest/search.js 2>&1 | tee "$R/70-demo-k6.txt"
    ;;
  aiops)
    pwsh -File ../scripts/aiops.ps1 \
      -DbInstanceId "$(terraform output -raw db_instance_id)" \
      -OutFile "$R/71-demo-aiops.md"
    ;;
  destroy)
    ask_vars
    terraform destroy -auto-approve 2>&1 | tail -5
    ;;
  *)
    sed -n '2,10p' "${BASH_SOURCE[0]}"; exit 1
    ;;
esac
