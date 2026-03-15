# Football Data Pipeline — GCP Data Engineering Project

End-to-end cloud data pipeline ingesting live football data from [Football-Data.org](https://www.football-data.org/), storing raw payloads in a data lake, transforming and loading them into a data warehouse, and exposing analytics through a live dashboard.

---

## Live Dashboard

[View Looker Studio Report →](https://lookerstudio.google.com/reporting/eb23b48c-c9e3-45b0-a92a-b36a56656bbc)

![Dashboard Preview](docs/screenshots/dashboard.png)

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        GCP Project                          │
│                                                             │
│  Cloud Scheduler ──► Cloud Run (Python/Flask)               │
│      (daily 03:00 UTC)    │                                 │
│                      ┌────┴────────┐                        │
│                      ▼             ▼                        │
│               Cloud Storage    BigQuery                     │
│               (raw JSON)    (analytical tables)             │
│                                   │                         │
│                            Looker Studio                    │
│                            (dashboard)                      │
└─────────────────────────────────────────────────────────────┘

Secret Manager ── API key injection at runtime
Artifact Registry ── Docker image storage
Cloud Build ── CI/CD on push to main
Terraform ── Infrastructure as Code (all resources)
```

---

## Tools and Concepts

| Area | Tools / Concepts |
|------|-----------------|
| Cloud Infrastructure | GCP (Cloud Run, GCS, BigQuery, Cloud Scheduler, Secret Manager, Artifact Registry) |
| Infrastructure as Code | Terraform — modular, remote state in GCS |
| Data Engineering | Extract → Load → Transform pipeline, partitioned BigQuery tables, streaming inserts |
| Containerization | Docker multi-stage build, Gunicorn WSGI server |
| CI/CD | Cloud Build — automated build, push and deploy on git push |
| Security | Least-privilege IAM, secrets in Secret Manager (never in env files or code) |
| Analytics | BigQuery SQL views, Looker Studio dashboard |

---

## Data Tracked

6 competitions updated daily:

| Code | Competition      |
|------|-----------------|
| PL   | Premier League  |
| PD   | La Liga         |
| BL1  | Bundesliga      |
| SA   | Serie A         |
| FL1  | Ligue 1         |
| CL   | Champions League|

Per competition: **match results**, **league standings**, **top scorers**

---

## Data Model

**Dataset:** `football_data` (BigQuery, EU location)

```
fact_matches          — one row per match, partitioned by match_date
fact_standings        — standings snapshots, partitioned by loaded_at
raw_scorers           — top scorers per run, partitioned by loaded_at

Views:
  vw_team_performance — W/D/L, goals, points, win% per team
  vw_season_stats     — goals, home/away advantage per competition
```

Raw JSON files are retained in GCS for 90 days under:
`gs://football-raw-{project}/competitions/{code}/{date}/`

---

## Pipeline Flow

```
1. Cloud Scheduler triggers POST /run on Cloud Run (daily 03:00 UTC)
2. For each of 6 competitions:
   a. Fetch /matches, /standings, /scorers from Football-Data.org API
   b. Upload raw JSON → Google Cloud Storage (data lake)
   c. Transform (flatten, type cast, normalize)
   d. Stream insert rows → BigQuery (fact_matches, fact_standings, raw_scorers)
3. Looker Studio reads BigQuery views for the dashboard
```

---

## Tech Stack

- **Python 3.11** — pipeline logic (Flask, requests, google-cloud-*)
- **Docker** — containerized runtime (multi-stage build)
- **Terraform 1.7+** — all GCP resources provisioned as code
- **Google Cloud Run** — serverless, scales to zero when idle
- **Google Cloud Storage** — raw data lake (JSON)
- **BigQuery** — analytical data warehouse (partitioned tables + views)
- **Cloud Scheduler** — cron orchestration
- **Cloud Build** — CI/CD pipeline
- **Looker Studio** — business intelligence dashboard
- **Secret Manager** — secure API key storage

---

## Screenshots

### GCP Infrastructure
![Cloud Run Service](docs/screenshots/cloud_run.png)
![BigQuery Tables](docs/screenshots/bigquery.png)
![Cloud Scheduler](docs/screenshots/scheduler.png)

### Dashboard
![Standings](docs/screenshots/dashboard.png)
---

## Repository Structure

```
football-data-pipeline/
├── src/
│   ├── main.py                    # Flask app (Cloud Run entry point)
│   ├── config.py                  # Environment configuration
│   ├── extractors/football_api.py # API client with rate limiting + retry
│   ├── transformers/              # matches.py · standings.py · scorers.py
│   └── loaders/                   # gcs.py · bigquery.py
├── schemas/                       # BigQuery JSON schemas
├── sql/views/                     # Analytical SQL views
├── terraform/
│   ├── main.tf / variables.tf / outputs.tf
│   └── modules/                   # apis · iam · storage · bigquery
│                                  # artifact_registry · cloud_run · scheduler
├── scripts/
│   ├── setup.sh                   # One-time GCP bootstrap
│   ├── deploy.sh                  # Build + push + deploy
│   └── run_local.sh               # Local Docker test
├── Dockerfile
└── cloudbuild.yaml
```

---

## Infrastructure Cost

All services operate within GCP free tiers:

| Service | Usage | Cost |
|---------|-------|------|
| Cloud Run | 1 call/day × ~5 min | Free tier |
| Cloud Scheduler | 1 job | Free (3 jobs/month free) |
| Cloud Storage | < 1 GB | ~$0.02/month |
| BigQuery | < 10 GB storage | Free tier |
| Artifact Registry | 1 image | < $0.10/month |

**Total: < $1/month**

---

## Setup

<details>
<summary>Deployment instructions (click to expand)</summary>

### Prerequisites
- Google Cloud SDK + authenticated account
- Terraform >= 1.7
- Docker Desktop
- Football-Data.org API key (free tier)
- GCP project with billing enabled

### 1. Bootstrap
```bash
cp .env.example .env          # fill in your values
./scripts/setup.sh <project-id> europe-west1
```

### 2. Provision infrastructure
```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# fill in terraform.tfvars
cd terraform && terraform apply
```

### 3. Build & deploy
```bash
./scripts/deploy.sh <project-id> europe-west1
```

### 4. Trigger manually
Go to **Cloud Scheduler** → `football-pipeline-daily` → **Force run**

</details>
