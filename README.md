# Jenkins Scripts Collection

A comprehensive collection of scripts, configurations, and guides for deploying, managing, and troubleshooting Jenkins in production environments.

📖 **[Wiki](https://github.com/shubhu-io/jenkins-script/wiki)** — Full documentation with guides and tutorials

## 📁 Directory Structure

```
jenkins-script/
├── installation/                    # Jenkins installation for 9 platforms
│   ├── amazon-linux/
│   ├── ubuntu/
│   ├── redhat/
│   ├── centos/
│   ├── debian/
│   ├── suse/
│   ├── windows/
│   ├── docker/
│   └── kubernetes/
│
├── pipelines/                       # Pipeline examples & shared libraries
│   ├── Jenkinsfile.declarative
│   ├── Jenkinsfile.scripted
│   ├── Jenkinsfile.multibranch
│   ├── Jenkinsfile.parallel
│   └── vars/
│
├── plugins/                         # Plugin management
├── github-webhook/                  # GitHub integration
├── credentials/                     # Credential management
├── backup-restore/                  # Backup & restore scripts
├── monitoring/                      # Health checks & metrics
├── updates/                         # Jenkins update procedures
├── agents/                          # Agent setup (SSH, JNLP)
├── jobs/                            # Job management scripts
├── ssl/                             # SSL/TLS with Nginx
├── security/                        # Security hardening & RBAC
├── troubleshooting/                 # Diagnostics & common issues
│
├── aws/                             # AWS service pipelines
│   ├── Jenkinsfile.ecr
│   ├── Jenkinsfile.ecs
│   ├── Jenkinsfile.eks
│   ├── Jenkinsfile.lambda
│   ├── Jenkinsfile.rds-migration
│   ├── Jenkinsfile.s3-cloudfront
│   └── Jenkinsfile.cloudformation
│
├── terraform/                       # Terraform CI/CD
│   ├── Jenkinsfile.terraform
│   ├── backend.tf.example
│   ├── drift-detection.sh
│   ├── terraform-apply.sh
│   └── terraform-destroy.sh
│
├── ansible/                         # Ansible automation
│   ├── Jenkinsfile.ansible
│   ├── playbook.yml
│   ├── inventory.ini
│   └── deploy.sh
│
├── helm/                            # Helm charts for Kubernetes
│   ├── Jenkinsfile.helm
│   ├── Chart.yaml
│   ├── values.yaml
│   ├── values-staging.yaml
│   ├── values-production.yaml
│   ├── templates/
│   └── deploy.sh
│
├── jenkins-execute-shell-aws/       # Execute Shell practice scripts
│   ├── ec2/                         # EC2 management (5 scripts)
│   ├── s3/                          # S3 operations (5 scripts)
│   ├── ecs-eks/                     # Container deployments (3 scripts)
│   ├── lambda/                      # Lambda functions (4 scripts)
│   ├── rds/                         # Database operations (3 scripts)
│   ├── cloudwatch/                  # Monitoring & logs (3 scripts)
│   ├── iam/                         # Security & roles (2 scripts)
│   ├── codepipeline/                # Pipeline triggers (1 script)
│   ├── cloudformation/              # Infrastructure as code (2 scripts)
│   └── general/                     # Utilities (3 scripts)
│
└── wiki/                            # GitHub Wiki documentation
```

## 🚀 Quick Start

### Docker (Fastest)
```bash
cd installation/docker
docker-compose up -d
```

### Ubuntu
```bash
cd installation/ubuntu
sudo ./install-jenkins.sh
```

### Amazon Linux
```bash
cd installation/amazon-linux
sudo ./install-jenkins.sh
```

### Kubernetes
```bash
cd installation/kubernetes
./deploy.sh
```

## 📚 Documentation

| Guide | Description |
|-------|-------------|
| [Installation](installation/) | Step-by-step for 9 platforms |
| [Pipelines](pipelines/) | Declarative, scripted, multibranch |
| [Plugins](plugins/) | Plugin installation & management |
| [Credentials](credentials/) | Secure credential handling |
| [GitHub Webhook](github-webhook/) | Auto-trigger on push |
| [SSL Setup](ssl/) | HTTPS with Nginx |
| [Security](security/) | RBAC & hardening |
| [Monitoring](monitoring/) | Health checks & metrics |
| [Backup & Restore](backup-restore/) | Data protection |
| [Agents](agents/) | Distributed builds |
| [Troubleshooting](troubleshooting/) | Common issues |

## ☁️ AWS Service Pipelines

| Service | Pipeline | Description |
|---------|----------|-------------|
| ECR | `Jenkinsfile.ecr` | Push Docker images to ECR |
| ECS | `Jenkinsfile.ecs` | Deploy to ECS Fargate |
| EKS | `Jenkinsfile.eks` | Deploy to EKS cluster |
| Lambda | `Jenkinsfile.lambda` | Deploy Lambda functions |
| RDS | `Jenkinsfile.rds-migration` | Database migrations |
| S3/CloudFront | `Jenkinsfile.s3-cloudfront` | Static site deployment |
| CloudFormation | `Jenkinsfile.cloudformation` | Stack management |

## 🔧 AWS Execute Shell Practice

Hands-on scripts you can paste directly into Jenkins Execute Shell:

| Category | Scripts | Description |
|----------|---------|-------------|
| EC2 | 5 | List, start/stop, create, snapshots, security groups |
| S3 | 5 | Create bucket, upload, sync, policies, versioning |
| ECS/EKS | 3 | Deploy, status checks, EKS deploy |
| Lambda | 4 | Deploy, invoke, versioning, rollback |
| RDS | 3 | Snapshots, restore, status |
| CloudWatch | 3 | Metrics, alarms, logs |
| IAM | 2 | Roles, credential audit |
| CodePipeline | 1 | Trigger pipelines |
| CloudFormation | 2 | Deploy, validate |
| General | 3 | Costs, cleanup, notifications |

**Total: 31 AWS practice scripts**

## 🛠️ Infrastructure as Code

### Terraform
```bash
cd terraform
./terraform-apply.sh          # Apply changes
./terraform-destroy.sh        # Destroy resources
./drift-detection.sh          # Detect changes
```

### Ansible
```bash
cd ansible
./deploy.sh                   # Deploy to servers
```

### Helm (Kubernetes)
```bash
cd helm
./deploy.sh                   # Deploy to cluster
```

## 📊 Essential Scripts

| Script | Purpose |
|--------|---------|
| `backup-restore/backup.sh` | Backup Jenkins data |
| `backup-restore/restore.sh` | Restore from backup |
| `monitoring/health-check.sh` | Check Jenkins health |
| `updates/update-jenkins.sh` | Update Jenkins safely |
| `plugins/install-plugins.sh` | Install plugins from list |
| `troubleshooting/diagnostic.sh` | Collect diagnostic info |
| `terraform/terraform-apply.sh` | Apply Terraform changes |
| `ansible/deploy.sh` | Deploy with Ansible |
| `helm/deploy.sh` | Deploy with Helm |

## ✅ Best Practices

1. **Always backup** before making changes
2. **Test updates** in staging first
3. **Use HTTPS** in production (see `ssl/`)
4. **Enable RBAC** (see `security/`)
5. **Monitor health** (see `monitoring/`)
6. **Version control** your Jenkinsfiles and JCasC configs
7. **Use agents** to distribute workload (see `agents/`)
8. **Rotate credentials** regularly (see `credentials/`)
9. **Use Execute Shell scripts** for hands-on practice

## 📋 Requirements

- Jenkins 2.400+ LTS
- Java 17+
- Linux or macOS (Windows scripts use .bat equivalents where noted)
- curl, wget, jq (for CLI scripts)
- AWS CLI (for AWS scripts)
- Terraform, Ansible, Helm (for IaC scripts)

## 🤝 Contributing

Each directory contains its own README with detailed usage instructions. Scripts include `--help` flags where applicable.

## 📖 Wiki

For comprehensive documentation, visit the [Wiki](https://github.com/shubhu-io/jenkins-script/wiki):

- [Home](https://github.com/shubhu-io/jenkins-script/wiki/Home)
- [Installation Guide](https://github.com/shubhu-io/jenkins-script/wiki/Installation)
- [Pipeline Basics](https://github.com/shubhu-io/jenkins-script/wiki/Pipeline-Basics)
- [AWS Practice Scripts](https://github.com/shubhu-io/jenkins-script/wiki/AWS-Practice-Scripts)
- [Terraform Pipelines](https://github.com/shubhu-io/jenkins-script/wiki/Terraform-Pipelines)
- [Helm Charts](https://github.com/shubhu-io/jenkins-script/wiki/Helm-Charts)
- [Best Practices](https://github.com/shubhu-io/jenkins-script/wiki/Best-Practices)
- [Troubleshooting](https://github.com/shubhu-io/jenkins-script/wiki/Troubleshooting)
