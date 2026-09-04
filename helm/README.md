# Jenkins + Helm Chart

## Overview

A production-ready Helm chart for deploying applications to Kubernetes, with a full CI/CD pipeline.

## Files

| File | Description |
|------|-------------|
| `Jenkinsfile.helm` | Pipeline: lint → template → package → push → deploy |
| `Chart.yaml` | Helm chart metadata |
| `values.yaml` | Default values |
| `values-staging.yaml` | Staging overrides |
| `values-production.yaml` | Production overrides |
| `templates/deployment.yaml` | Kubernetes Deployment template |
| `templates/service.yaml` | Kubernetes Service template |
| `templates/ingress.yaml` | Kubernetes Ingress template |
| `deploy.sh` | Helm deploy wrapper with rollback |

## Chart Structure

```
helm/
├── Chart.yaml
├── values.yaml
├── values-staging.yaml
├── values-production.yaml
├── templates/
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── _helpers.tpl
│   ├── configmap.yaml
│   ├── secret.yaml
│   ├── hpa.yaml
│   ├── pdb.yaml
│   └── serviceaccount.yaml
└── deploy.sh
```

## Quick Deploy

```bash
# Staging
./deploy.sh staging

# Production
./deploy.sh production

# Dry run
./deploy.sh staging --dry-run
```

## Pipeline Usage

```groovy
// In Jenkinsfile
stage('Deploy') {
    steps {
        sh """
            helm upgrade --install myapp ./helm/myapp \
                --namespace myapp \
                --values ./helm/myapp/values.yaml \
                --values ./helm/myapp/values-${ENVIRONMENT}.yaml \
                --set image.tag=${GIT_COMMIT_SHORT} \
                --wait --timeout 5m
        """
    }
}
```

## Chart Dependencies

Add to `Chart.yaml`:

```yaml
dependencies:
  - name: postgresql
    version: "13.x.x"
    repository: "https://charts.bitnami.com/bitnami"
    condition: postgresql.enabled
```

## Helm Commands

```bash
# Lint chart
helm lint ./helm/myapp

# Template render
helm template myapp ./helm/myapp -f values-staging.yaml

# Package
helm package ./helm/myapp

# Push to OCI registry
helm push myapp-0.1.0.tgz oci://registry.example.com/charts

# Install
helm install myapp ./helm/myapp -n myapp --create-namespace

# Upgrade
helm upgrade myapp ./helm/myapp -n myapp

# Rollback
helm rollback myapp <revision> -n myapp

# History
helm history myapp -n myapp
```

## Best Practices

1. **Always use `--wait`** to ensure pods are ready
2. **Set resource requests/limits** for every container
3. **Use PDBs** to maintain availability during disruptions
4. **Use HPA** for auto-scaling based on metrics
5. **Helm test** to verify deployments
6. **Version your chart** with every release
