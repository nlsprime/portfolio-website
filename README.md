# Portfolio website: Azure Container Apps, Terraform and Azure DevOps

My personal portfolio site, built as a hands-on DevOps project. A small Python (Flask) app is packaged with Docker, its infrastructure is defined in Terraform, and two Azure DevOps pipelines take every change from a `git push` to production on **Azure Container Apps**, with tests, an approval gate for infrastructure, and an automated health check.

**Live site:** https://portfolio.nlsprime.com

> This repository is a public mirror. Day-to-day work happens in a private Azure DevOps repo, where the pipelines run.

---

## Architecture

```mermaid
flowchart LR
    dev[Developer laptop<br/>VS Code + WSL] -->|git push / pull request| repo[Azure Repos<br/>private]
    repo -->|app/ changes| app[App pipeline<br/>test, build, push, deploy]
    repo -->|infra/terraform changes| infra[Infra pipeline<br/>plan, approval, apply]
    app -->|docker push| ghcr[(GitHub Container<br/>Registry)]
    app -->|az containerapp update| aca[Azure Container Apps<br/>scale to zero]
    infra -->|terraform apply| azure[Azure resources<br/>RG, Log Analytics,<br/>Container Apps env + app]
    ghcr -->|image pull| aca
    aca --> logs[(Log Analytics)]
    user[Visitors] -->|HTTPS| aca
```

## How a change reaches production

1. I work on a branch and open a **pull request** in Azure Repos.
2. After review and merge to `main`, the **app pipeline** runs:
   1. installs dependencies and runs the **pytest** suite
   2. builds the Docker image, tagged with the build ID and `latest`
   3. pushes it to **GitHub Container Registry**
   4. deploys it with `az containerapp update`, which creates a new revision
   5. runs a **smoke test** against `/healthz`, and fails the run if the site isn't healthy
3. Changes under `infra/terraform/` trigger the **infra pipeline** instead: `terraform plan`, a **manual approval** in the `portfolio-infra` environment, then `terraform apply` of exactly the plan that was reviewed.

**Rollback** means pointing the app at a previous image tag, which takes about a minute with no rebuild. **Fixing forward** means reverting the bad pull request, so `main` matches what should be live.

## Tech stack, and why

| Area | Choice | Why |
|---|---|---|
| App | Python, Flask, Gunicorn | Small and readable. Exposes `/healthz` and Prometheus `/metrics`. |
| Container | Docker (multi-stage, non-root user) | Build once, run the same image everywhere |
| Registry | GitHub Container Registry (public image) | Free for public images, and no registry credentials needed to pull |
| Hosting | Azure Container Apps (consumption plan, 0–1 replicas) | Managed HTTPS, revisions and scale-to-zero for about $0 a month |
| Infrastructure as code | Terraform (azurerm 4.x), remote state in Azure Storage with locking | Reviewable, repeatable infrastructure |
| CI/CD | Azure DevOps Pipelines (YAML) | Approval gates, environments and deployment history |
| Logs | Log Analytics workspace with a daily cap | Visibility without a surprise bill |

## Security decisions

- **No stored cloud secrets.** Pipelines sign in to Azure with **workload identity federation** (OIDC).
- **Least privilege.** The pipeline identity has Contributor plus data access to the Terraform state account only. An unused RBAC Administrator role was removed after the move off AKS.
- **Gated infrastructure.** Every Terraform apply needs a human approval of the saved plan. Day-to-day accounts can approve but can't change the gate.
- **Clear ownership.** Terraform owns the infrastructure; the app pipeline owns the running image and version (`lifecycle.ignore_changes`).
- **No secrets in git.** The history is scanned with gitleaks, and `terraform.tfvars`, `backend.hcl` and state are git-ignored.

## Cost: from AKS to Container Apps

The first version ran on **Azure Kubernetes Service** (one node, a load balancer, public IPs, a disk and Azure Container Registry). That cost about **$95 a month** for a single small site. I moved it to **Azure Container Apps** on the consumption plan with scale-to-zero, and to GitHub Container Registry, which brought it to **about $0 a month**. The trade-off is a short cold start after idle periods. The Kubernetes setup is kept in `infra/terraform-aks/` and `k8s/` for practice.

## Problems I hit, and how I fixed them

- **First Container Apps deploy failed** with `MissingSubscriptionRegistration`. I registered the `Microsoft.App` resource provider, then ran a **fresh** plan rather than re-running a stale one.
- **A "no-op" plan showed drift.** Azure had added a default `Consumption` workload profile. I described it in Terraform instead of ignoring it, so code and reality match.
- **Image pushes failed as "unauthenticated".** The pipeline log showed the push going to `dhcr.io`: a typo in the service connection's registry URL. Lesson: read the exact command in the log, not just the error message.
- **Rollback versus revert.** Rolling back changed what was running, but `main` still had the change. A revert pull request fixed it properly.

## Repository layout

```
app/                    Flask app, Dockerfile, tests
  public/               Static site (HTML, CSS)
  tests/                pytest suite
infra/
  bootstrap/            One-time script that creates the Terraform state storage
  terraform/            Live infrastructure (Azure Container Apps)
  terraform-aks/        Previous AKS setup, kept for Kubernetes practice
k8s/                    Kubernetes manifests (practice only)
pipelines/
  app-pipeline.yml      Test, build, push, deploy, smoke test
  infra-pipeline.yml    Terraform plan, approval, apply
  variables.yml         Shared, non-secret settings
```

## Run it locally

Requires Python 3.12+ and Docker.

```bash
cd app
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
pytest                      # run the tests
python app.py               # http://localhost:3000

# or in Docker
docker build -t portfolio:local .
docker run --rm -p 3000:3000 portfolio:local
```

## What's next

- Custom domain (`portfolio.nlsprime.com`) with a managed certificate
- Monitoring and alerting: uptime checks and Azure Monitor alerts
- Projects data file and a Markdown blog, published through the same pipeline
- Kubernetes practice with Prometheus and Grafana

## License

Copyright © 2026 Evan Norton. All rights reserved. The code is public for portfolio purposes only; see [LICENSE](LICENSE).
