# Jenkins on Kubernetes

## Quick Deploy

```bash
chmod +x deploy.sh
./deploy.sh
```

## Prerequisites

- Kubernetes cluster (1.25+)
- `kubectl` configured and connected
- Helm 3.x installed
- Storage class available for persistent volumes

## Deployment Methods

### Method 1: Helm Chart (Recommended)

The `deploy.sh` script uses the official Jenkins Helm chart:

```bash
./deploy.sh
```

Customize via `values.yaml` — see the file for all options.

### Method 2: Plain Manifests

```bash
kubectl apply -f jenkins-agent-deployment.yaml
```

## Architecture

```
┌─────────────────────────────────────────┐
│  Kubernetes Cluster                     │
│                                         │
│  ┌─────────────┐  ┌──────────────────┐  │
│  │   Jenkins    │  │  Jenkins Agent   │  │
│  │  (Master)    │  │  (Pod Template)  │  │
│  │  PVC: 20Gi   │  │  Ephemeral       │  │
│  └─────────────┘  └──────────────────┘  │
│                                         │
│  ┌──────────────────────────────────┐   │
│  │  Service: LoadBalancer/NodePort  │   │
│  └──────────────────────────────────┘   │
└─────────────────────────────────────────┘
```

## Agent Pod Templates

The `values.yaml` configures dynamic agent pods with:
- Docker (DinD sidecar)
- Git
- kubectl
- Python
- Custom labels for pipeline matching

Use in Jenkinsfile:

```groovy
pipeline {
    agent {
        kubernetes {
            label 'docker-agent'
            yaml '''
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: docker
    image: docker:24.0
    command: ['cat']
    tty: true
'''
        }
    }
    stages {
        stage('Build') {
            steps {
                container('docker') {
                    sh 'docker build -t myapp .'
                }
            }
        }
    }
}
```

## Exposing Jenkins

### LoadBalancer (Cloud)

Already configured in `values.yaml` for AWS/GCP/Azure.

### Ingress (Custom Domain)

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: jenkins
  annotations:
    nginx.ingress.kubernetes.io/ssl-redirect: "true"
spec:
  tls:
  - hosts:
    - jenkins.example.com
    secretName: jenkins-tls
  rules:
  - host: jenkins.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: jenkins
            port:
              number: 8080
```

## Cleanup

```bash
helm uninstall jenkins -n jenkins
kubectl delete namespace jenkins
```

## Troubleshooting

- **Pod stuck in Pending:** Check PVC provisioning and node resources
- **Agent pods failing to connect:** Ensure Jenkins URL is reachable from pods
- **Permission errors:** Check RBAC and service account tokens
