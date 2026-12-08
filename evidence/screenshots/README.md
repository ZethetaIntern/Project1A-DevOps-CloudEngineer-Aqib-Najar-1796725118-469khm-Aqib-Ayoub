# Tool Configuration & Verification Screenshots

Real local execution and dashboard import evidence captured during validation:

| File | Evidence |
|---|---|
| `01-python-gates-tests.png` | `test_canary_analysis.py` (5/5 PASS), `test_deployment_window.py` (9/9 PASS), `backfill_batches.py --dry-run` |
| `02-opa-policy-tests.png` | `opa test --ignore='*.yaml' pipeline/policies -v` (4/4 PASS) |
| `03-terraform-validate.png` | `terraform init -backend=false` & `terraform validate` (`Success! The configuration is valid.`) |
| `04-trivy-iac-summary.png` | Trivy IaC/config scan summary table (`0` misconfigurations across ArgoCD, Kyverno, root Terraform, most Helm templates) |
| `04-trivy-iac-details-helm.png` | Trivy IaC/config scan findings detail (Helm deployment & upstream EKS module) |
| `04-trivy-iac-details-tf.png` | Trivy IaC/config scan findings detail (audit-bucket module — 0 Critical / 0 High) |
| `05-helm-lint.png` | `helm lint pipeline/helm/novapay -f pipeline/helm/novapay/values-production.yaml` (`1 chart(s) linted, 0 chart(s) failed`) |
| `06-grafana-engineering.png` | Grafana import of `dashboards/grafana/engineering.json` |
| `07-grafana-regulatory.png` | Grafana import of `dashboards/grafana/regulatory.json` |
| `08-grafana-management.png` | Grafana import of `dashboards/grafana/management.json` |
