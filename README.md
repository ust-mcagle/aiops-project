# AIDev-AIOps Project

A PowerShell cheat sheet website on AWS, built with two AI agents. A coding agent reviews every pull request against the AWS Well-Architected Framework. An AIOps agent reads a CloudWatch alarm and recommends an infrastructure change. A person approves each step.

SEIS 616, University of St. Thomas. Scenario: Example 1 (LAMP stack, then RDS with a read replica).

## Workflow and services

Steps 1 to 4 are the build side. Steps 5 to 8 are the operations side. Purple boxes are AI agents, teal boxes are AWS services, and gray boxes are GitHub or a person.

```mermaid
flowchart TD
    A["1 Commit<br/>Git, GitHub<br/>app/, terraform/"] --> B["2 Code review<br/>GitHub Actions, Gemini API<br/>scripts/review.ps1<br/>.github/workflows/ai-review.yml<br/>knowledge/well-architected.md"]
    B --> C["3 Approve<br/>Person merges<br/>GitHub pull request"]
    C --> D["4 Deploy<br/>Terraform, EC2, VPC<br/>terraform/main.tf<br/>user_data_db.sh, user_data_web.sh"]
    D --> E["5 Monitor<br/>CloudWatch alarm, k6 load test<br/>terraform/monitoring.tf<br/>loadtest/search.js"]
    E --> F["6 Alert<br/>Amazon SNS email<br/>terraform/monitoring.tf"]
    F --> G["7 AIOps agent<br/>PowerShell, AWS CLI, Gemini API<br/>scripts/aiops.ps1<br/>knowledge/aiops.md"]
    G --> H["8 Approve<br/>GitHub pull request 5<br/>terraform/rds.tf<br/>app/index.php"]
    classDef ai fill:#EEEDFE,stroke:#534AB7,color:#26215C
    classDef aws fill:#E1F5EE,stroke:#0F6E56,color:#04342C
    classDef plain fill:#EFEFEF,stroke:#5E5E5E,color:#2C2C2C
    class B,G ai
    class D,E,F aws
    class A,C,H plain
```

## Repository layout

| Path | Purpose |
| --- | --- |
| `app/` | PHP search page |
| `data/` | Cheat sheet data (CSV) |
| `scripts/export-cheatsheets.ps1` | Generates the data |
| `scripts/review.ps1` | Coding agent (runs in GitHub Actions) |
| `scripts/aiops.ps1` | AIOps agent (runs on a local machine) |
| `knowledge/well-architected.md` | Coding agent knowledge base |
| `knowledge/aiops.md` | AIOps agent knowledge base |
| `terraform/` | Infrastructure as code |
| `loadtest/search.js` | k6 load test |
| `evidence/` | Saved load test, alarm and agent output |
| `.github/workflows/ai-review.yml` | Runs the coding agent on every pull request |

## Run it

Requirements: Terraform, AWS CLI with credentials, PowerShell 7, k6, and the GitHub CLI.

```bash
cd terraform
export TF_VAR_db_password="<choose a password>"
export TF_VAR_alert_email="<your email>"
terraform init
terraform apply
terraform output -raw site_url
```

Load test, then the AIOps agent:

```bash
SITE_URL="$(terraform output -raw site_url)" k6 run ../loadtest/search.js
pwsh -File ../scripts/aiops.ps1 -DbInstanceId "$(terraform output -raw db_instance_id)"
```

## Secrets

No keys or passwords are stored in this repository. The Gemini API key lives only in the GitHub Actions secret `GEMINI_API_KEY` and, on the local machine, in the macOS Keychain. Terraform state and the `results/` folder are git-ignored.

## Results

| Metric | One database VM | RDS with read replica |
| --- | --- | --- |
| Requests per second | 2.97 | 3.04 |
| Median latency | 6.72 s | 6.86 s |
| 95th percentile latency | 6.95 s | 11.47 s |
| Failed requests | 0 of 725 | 0 of 745 |

RDS with a read replica did not improve this test. A possible cause is the small instance size (db.t3.micro), which has not been tested.
