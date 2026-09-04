# Jenkins Agent/Node Setup

## Overview

Jenkins uses agents (nodes) to distribute build work across machines. This directory contains scripts for setting up different types of agents.

## Agent Types

| Type | Description | Best For |
|------|-------------|----------|
| **SSH Agent** | Linux/Mac machines connected via SSH | Long-running agents, custom environments |
| **JNLP Agent** | Java Web Start agents (any OS) | Windows agents, firewalled machines |
| **Docker Agent** | Ephemeral containers per build | Isolation, clean environments |
| **Kubernetes Agent** | Pods as agents | Cloud-native, auto-scaling |

## Files

| Script | Description |
|--------|-------------|
| `setup-ssh-agent.sh` | Register a remote Linux/Mac agent via SSH |
| `setup-jnlp-agent.sh` | Download and run JNLP agent on any machine |

## SSH Agent Setup

```bash
# On the remote machine: generate SSH key
ssh-keygen -t ed25519 -f ~/.ssh/jenkins_agent -N ""

# Copy public key to remote machine
ssh-copy-id -i ~/.ssh/jenkins_agent.pub user@remote-host

# Register the agent
./setup-ssh-agent.sh --host remote-host --user jenkins --key ~/.ssh/jenkins_agent
```

## JNLP Agent Setup

```bash
# Get the agent secret from Jenkins UI:
# Manage Jenkins > Nodes > New Node > Launch agent

./setup-jnlp-agent.sh \
    --url http://jenkins:8080 \
    --secret <agent-secret> \
    --name my-agent \
    --labels "docker linux"
```

## Docker Agent (via Jenkinsfile)

```groovy
pipeline {
    agent {
        docker {
            image 'node:20'
            label 'docker'
            args '-v /var/run/docker.sock:/var/run/docker.sock'
        }
    }
    stages {
        stage('Build') {
            steps {
                sh 'npm ci && npm run build'
            }
        }
    }
}
```

## Kubernetes Agent (via Jenkinsfile)

```groovy
pipeline {
    agent {
        kubernetes {
            yaml '''
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: maven
    image: maven:3.9-eclipse-temurin-17
    command: ['sleep']
    args: ['infinity']
  - name: docker
    image: docker:24.0-dind
    securityContext:
      privileged: true
'''
        }
    }
    stages {
        stage('Build') {
            steps {
                container('maven') {
                    sh 'mvn clean package'
                }
            }
        }
        stage('Docker Build') {
            steps {
                container('docker') {
                    sh 'docker build -t myapp .'
                }
            }
        }
    }
}
```

## Agent Labels

Labels route builds to specific agents:

```groovy
// In Jenkinsfile
agent { label 'linux && docker' }

// In freestyle jobs
// Build Environment > Restrict where this project runs > Label expression
```

Common label conventions:
- OS: `linux`, `windows`, `macos`
- Tools: `docker`, `kubernetes`, `maven`, `node`
- Environment: `staging`, `production`, `gpu`
- Tier: `high-perf`, `standard`

## Managing Agents via Jenkins CLI

```bash
# List agents
java -jar jenkins-cli.jar -s http://localhost:8080/ list-nodes

# Disable an agent
java -jar jenkins-cli.jar -s http://localhost:8080/ offline-node <agent-name> -m "Maintenance"

# Re-enable an agent
java -jar jenkins-cli.jar -s http://localhost:8080/ online-node <agent-name>
```

## Troubleshooting

- **Agent offline:** Check SSH key, network connectivity, Java version
- **JNLP not connecting:** Ensure port 50000 is open, check firewall
- **Docker socket permission denied:** Add user to docker group: `sudo usermod -aG docker jenkins`
- **Kubernetes pods stuck pending:** Check resource quotas and PVC provisioning
