#!/usr/bin/env bash
# =============================================================================
# AIDev-AIOps demo runner. Run from the repo root: cd ~/aiops-project
#
#   ./scripts/demo.sh build      1. Deploy the site on AWS (~10 min)
#   ./scripts/demo.sh check      2. Wait until the site works (~8 min more)
#   ./scripts/demo.sh loadtest   3. Terminal 1: 4-minute load test
#   ./scripts/demo.sh aiops      4. Terminal 2: run when the alarm shows ALARM
#   ./scripts/demo.sh destroy    5. After the demo: delete everything on AWS
#
# Act 1 (coding agent) is shown on GitHub pull requests 2 and 3. No commands.
# Needs: terraform, AWS CLI, pwsh, k6, curl, Gemini key in the macOS Keychain.
# No secrets are stored here. The DB password and email are typed at a prompt.
# =============================================================================

set -euo pipefail   # stop on any error

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # repo root
TF="$ROOT/terraform"
R="$ROOT/results"   # saved output; git ignores this folder
mkdir -p "$R"
cd "$TF"            # Terraform commands run in this folder

# Ask for the two values Terraform needs, unless they are already set.
# Use the same values as the first deploy. A new password changes the database.
ask_vars() {
  if [ -z "${TF_VAR_db_password:-}" ]; then
    read -r -s -p "Choose a DB password: " TF_VAR_db_password; echo
    export TF_VAR_db_password
  fi
  if [ -z "${TF_VAR_alert_email:-}" ]; then
    read -r -p "Alert email: " TF_VAR_alert_email
    export TF_VAR_alert_email
  fi
  unset TF_VAR_repo_raw_base || true   # clear any leftover override
}

case "${1:-}" in

  # 1. Deploy a web server, a separate database server, and the CPU alarm
  #    with its email topic. Skip if the site is already deployed.
  build)
    terraform version | head -1; aws --version; pwsh --version; k6 version
    ask_vars
    git -C "$ROOT" checkout main    # main = the two-tier design
    git -C "$ROOT" pull
    terraform init -input=false
    terraform apply -auto-approve 2>&1 | tail -8
    echo
    echo "Site: $(terraform output -raw site_url)"
    echo "Click 'Confirm subscription' in the AWS email, or no alarm email arrives."
    echo "Then run: ./scripts/demo.sh check"
    ;;

  # 2. Servers keep installing and loading data after Terraform finishes.
  #    Retry every 15 s (max 15 min) until a search returns "20 result(s)".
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

  # 3. TERMINAL 1. 20 users search for terms that match nothing for 4 minutes.
  #    Each search scans all ~290,000 rows, so database CPU hits about 100%.
  #    The alarm shows ALARM at about 2:30 to 3:00. Output: results/70-demo-k6.txt
  loadtest)
    echo "4-minute load test. Run './scripts/demo.sh aiops' in terminal 2 when ALARM shows."
    SITE_URL="$(terraform output -raw site_url)" k6 run ../loadtest/search.js 2>&1 | tee "$R/70-demo-k6.txt"
    ;;

  # 4. TERMINAL 2. Run as soon as ALARM shows, while k6 is still running.
  #    The alarm clears about 1 minute after the test ends.
  #    scripts/aiops.ps1 reads the alarm and CPU metrics from AWS, adds
  #    knowledge/aiops.md, asks Gemini, and prints one recommended change
  #    (RDS with a read replica). Output: results/71-demo-aiops.md
  aiops)
    pwsh -File ../scripts/aiops.ps1 \
      -DbInstanceId "$(terraform output -raw db_instance_id)" \
      -OutFile "$R/71-demo-aiops.md"
    ;;

  # 5. Delete everything Terraform created so AWS stops charging.
  destroy)
    ask_vars
    terraform destroy -auto-approve 2>&1 | tail -5
    ;;

  *)
    echo "Usage: ./scripts/demo.sh build | check | loadtest | aiops | destroy"
    echo "  build     deploy the site on AWS (skip if already deployed)"
    echo "  check     wait until the site returns data"
    echo "  loadtest  terminal 1: 4-minute load test"
    echo "  aiops     terminal 2: run when the alarm shows ALARM"
    echo "  destroy   delete everything after the demo"
    exit 1
    ;;
esac
