# Helm Charts

Kubernetes deployment with Helm and Jenkins.

## Chart Structure

```
helm/
├── Chart.yaml                 # Chart metadata
├── values.yaml                # Default values
├── values-staging.yaml        # Staging overrides
├── values-prod.yaml           # Production overrides
├── templates/
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── configmap.yaml
│   ├── secret.yaml
│   ├── hpa.yaml               # Horizontal Pod Autoscaler
│   └── _helpers.tpl           # Template helpers
├── scripts/
│   └── deploy.sh              # Deployment script
```

## Deploy Script

```bash
#!/bin/bash
set -e

CHART_NAME="${CHART_NAME:-myapp}"
NAMESPACE="${NAMESPACE:-default}"
VALUES_FILE="${VALUES_FILE:-values-staging.yaml}"
RELEASE_NAME="${RELEASE_NAME:-myapp-release}"

echo "Deploying ${CHART_NAME} to ${NAMESPACE}..."

# Update dependencies
helm dependency update .

# Upgrade or install
helm upgrade --install "${RELEASE_NAME}" . \
    --namespace "${NAMESPACE}" \
    --values "${VALUES_FILE}" \
    --set image.tag="${BUILD_NUMBER}" \
    --wait \
    --timeout 300s

# Verify deployment
helm status "${RELEASE_NAME}" --namespace "${NAMESPACE}"
```

## Jenkins Pipeline

```groovy
pipeline {
    agent any
    
    stages {
        stage('Lint') {
            steps {
                sh 'helm lint helm/'
            }
        }
        
        stage('Template') {
            steps {
                sh 'helm template myapp helm/ -f helm/values-staging.yaml'
            }
        }
        
        stage('Deploy to Staging') {
            steps {
                sh '''
                    helm upgrade --install myapp helm/ \
                        --namespace staging \
                        -f helm/values-staging.yaml \
                        --set image.tag=${BUILD_NUMBER}
                '''
            }
        }
        
        stage('Deploy to Production') {
            when { branch 'main' }
            steps {
                sh '''
                    helm upgrade --install myapp helm/ \
                        --namespace production \
                        -f helm/values-prod.yaml \
                        --set image.tag=${BUILD_NUMBER}
                '''
            }
        }
    }
}
```

## Values Files

### values-staging.yaml

```yaml
replicaCount: 1

image:
  repository: 123456789.dkr.ecr.us-east-1.amazonaws.com/myapp
  tag: "latest"

resources:
  limits:
    cpu: 250m
    memory: 256Mi

autoscaling:
  enabled: false
```

### values-prod.yaml

```yaml
replicaCount: 3

image:
  repository: 123456789.dkr.ecr.us-east-1.amazonaws.com/myapp
  tag: "latest"

resources:
  limits:
    cpu: 500m
    memory: 512Mi

autoscaling:
  enabled: true
  minReplicas: 3
  maxReplicas: 10
```

## Best Practices

1. **Use namespaces** — Isolate environments
2. **Externalize secrets** — Use External Secrets Operator
3. **Set resource limits** — Prevent resource exhaustion
4. **Use health checks** — liveness and readiness probes
5. **Version your charts** — Use semantic versioning
