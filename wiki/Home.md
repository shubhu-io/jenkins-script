# Jenkins Scripts Collection

Welcome to the **Jenkins Scripts Collection** wiki! This repository contains comprehensive Jenkins installation guides, pipeline examples, AWS cloud practice scripts, and DevOps automation tools.

## Quick Links

| Guide | Description |
|-------|-------------|
| [Installation](Installation) | Step-by-step Jenkins installation for all platforms |
| [Pipeline Basics](Pipeline-Basics) | Introduction to Jenkins Pipeline syntax |
| [AWS Practice Scripts](AWS-Practice-Scripts) | Execute Shell scripts for AWS services |
| [Terraform Pipelines](Terraform-Pipelines) | CI/CD with Terraform and Jenkins |
| [Helm Charts](Helm-Charts) | Kubernetes deployment with Helm |
| [Troubleshooting](Troubleshooting) | Common issues and solutions |
| [Best Practices](Best-Practices) | Production-ready Jenkins patterns |

## Repository Structure

```
jenkins-script/
├── installation/          # Installation guides for 9 platforms
│   ├── amazon-linux/
│   ├── centos/
│   ├── debian/
│   ├── docker/
│   ├── kubernetes/
│   ├── redhat/
│   ├── suse/
│   ├── ubuntu/
│   └── windows/
├── pipelines/             # Complete pipeline examples
├── plugins/               # Plugin installation & management
├── credentials/           # Credential management
├── github-webhook/        # GitHub integration
├── ssl/                   # SSL/TLS configuration
├── security/              # Security hardening
├── monitoring/            # Monitoring setup
├── backup-restore/        # Backup strategies
├── agents/                # Agent management
├── jobs/                  # Job configuration
├── updates/               # Update procedures
├── troubleshooting/       # Common issues
├── aws/                   # AWS service pipelines
├── terraform/             # Terraform integration
├── ansible/               # Ansible integration
├── helm/                  # Helm charts
└── jenkins-execute-shell-aws/  # Execute Shell practice scripts
    ├── ec2/
    ├── s3/
    ├── ecs-eks/
    ├── lambda/
    ├── rds/
    ├── cloudwatch/
    ├── iam/
    ├── codepipeline/
    ├── cloudformation/
    └── general/
```

## Getting Started

1. **Install Jenkins** — Follow the [Installation Guide](Installation) for your platform
2. **Configure Plugins** — Check [Plugin Management](Plugins) 
3. **Create Your First Pipeline** — See [Pipeline Basics](Pipeline-Basics)
4. **Practice AWS Commands** — Use [Execute Shell Scripts](AWS-Practice-Scripts)

## Contributing

All scripts follow these conventions:
- Shell scripts use `#!/usr/bin/env bash` with `set -euo pipefail`
- Pipelines use declarative syntax
- All scripts are production-ready examples
