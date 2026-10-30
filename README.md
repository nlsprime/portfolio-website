# Portfolio site – DevOps project
 
A personal IT career portfolio, built and deployed end to end with a DevOps toolchain:
 
| Area | Tool |
|---|---|
| Source control | Azure Repos (git) |
| CI/CD | Azure Pipelines (YAML) |
| Cloud | Microsoft Azure |
| Containers | Docker |
| Orchestration | Kubernetes (AKS) |
| Monitoring | Prometheus + Grafana |
| Infrastructure as Code | Terraform |
| App | Python (Flask, pytest, Gunicorn) |
| Editor | VS Code |
 
## How it fits together
 
```
 VS Code ──git push──▶ Azure Repos
                          │
          ┌───────────────┴────────────────┐
          ▼                                ▼
  infra-pipeline.yml               app-pipeline.yml
  terraform plan                   pytest
  ── approval ──                   docker build ──▶ ACR
  terraform apply                  kubectl apply ──▶ AKS
          │                                         │
          ▼                                         ▼
  Resource group, ACR, AKS          portfolio-site pods (public IP)
                                                    ▲
                                    Prometheus scrapes /metrics
                                    Grafana dashboards
```
 
## Repository layout
 
```
app/                    Python Flask site (placeholder content), tests, Dockerfile
  public/               HTML/CSS – edit index.html to add your content
infra/bootstrap/        One-time script that creates Terraform state storage
infra/terraform/        Resource group, container registry, AKS cluster
k8s/                    Namespace, Deployment, Service manifests
monitoring/             Prometheus/Grafana Helm values, ServiceMonitor, alerts
pipelines/              Azure Pipelines YAML + shared variables
```
 
## Run it locally
 
```bash
cd app
python3 -m venv .venv               # first time only
source .venv/bin/activate
pip install -r requirements-dev.txt
pytest
python app.py                       # http://localhost:3000
```
 
With Docker:
 
```bash
cd app
docker build -t portfolio-site .
docker run -p 3000:3000 portfolio-site
```
 
Endpoints: `/` (site), `/healthz` (health check), `/metrics` (Prometheus).
 
## Setting it up in Azure
 
Follow the step-by-step guide (`Portfolio-DevOps-Guide.docx`), phase by phase.
 
## Tearing it down
 
AKS costs money while it runs. To delete everything Terraform created:
 
```bash
cd infra/terraform
terraform destroy
