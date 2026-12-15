#!/usr/bin/env bash
# =============================================================================
# AIDev-AIOps demo. Run from the repo root: [cd ~/aiops-project]
#
#   Setup     [./scripts/demo.sh build]      deploy the site on AWS
#             [./scripts/demo.sh check]      wait until the site works
#   Steps 1-5 Act 1: coding agent reviews pull requests 2 and 3 on GitHub
#   Step 6    Explain the CPU alarm and the load test
#   Step 7    [./scripts/demo.sh loadtest]   start the load test
#   Step 8    Watch the alarm go to ALARM; the email arrives
#   Step 9    [./scripts/demo.sh aiops]      run the AIOps agent
#   Steps 10+ Pull request 5, results, close
#   Cleanup   [./scripts/demo.sh destroy]    delete everything on AWS
#
# No secrets are stored here. The DB password and email are typed at a prompt.
# =============================================================================

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF="$ROOT/terraform"
R="$ROOT/results"   # saved output (git ignores it)
mkdir -p "$R"
cd "$TF"

# Ask for the DB password and alert email unless already set.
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

  # SETUP (a): deploy the two-tier system: web server, database server,
  # CPU alarm, and email topic. Skip if already deployed.
  build)
    terraform version | head -1; aws --version; pwsh --version; k6 version
    ask_vars
    git -C "$ROOT" checkout main
    git -C "$ROOT" pull
    terraform init -input=false
    terraform apply -auto-approve 2>&1 | tail -8
    echo
    echo "Site: $(terraform output -raw site_url)"
    echo "Click 'Confirm subscription' in the AWS email, then run: ./scripts/demo.sh check"
    ;;

  # SETUP (b): wait until a search returns "20 result(s)".
  check)
    URL="$(terraform output -raw site_url)"
    echo "Waiting for $URL (data load takes about 8 minutes)..."
    for i in $(seq 1 60); do
      if curl -s --max-time 10 "$URL/?q=file" | grep -q "20 result(s)"; then
        echo "READY: the site returns 20 result(s). Open $URL in the browser."
        exit 0
      fi
      sleep 15
    done
    echo "Not ready after 15 minutes. Check the servers in the AWS console."; exit 1
    ;;

  # STEP 7 (terminal 1): 20 users search for terms that match nothing for
  # 4 minutes. Every search scans all ~290,000 rows, so database CPU hits ~100%.
  # STEP 8: at about 2:30 to 3:00 the alarm shows ALARM and the email arrives.
  loadtest)
    echo "4-minute load test. When ALARM shows, run './scripts/demo.sh aiops' in terminal 2."
    SITE_URL="$(terraform output -raw site_url)" k6 run ../loadtest/search.js 2>&1 | tee "$R/70-demo-k6.txt"
    ;;

  # STEP 9 (terminal 2): run when ALARM shows, while the load test is running.
  # The agent reads the alarm and CPU metrics from AWS, adds its knowledge file,
  # asks Gemini, and prints one recommended change (RDS with a read replica).
  aiops)
    pwsh -File ../scripts/aiops.ps1 \
      -DbInstanceId "$(terraform output -raw db_instance_id)" \
      -OutFile "$R/71-demo-aiops.md"
    ;;

  # CLEANUP: delete everything so AWS stops charging.
  destroy)
    ask_vars
    terraform destroy -auto-approve 2>&1 | tail -5
    ;;

  *)
    echo "Usage: ./scripts/demo.sh build | check | loadtest | aiops | destroy"
    echo "  build     deploy the site on AWS"
    echo "  check     wait until the site returns data"
    echo "  loadtest  step 7, terminal 1: 4-minute load test"
    echo "  aiops     step 9, terminal 2: run when the alarm shows ALARM"
    echo "  destroy   delete everything after the demo"
    exit 1
    ;;
esac
