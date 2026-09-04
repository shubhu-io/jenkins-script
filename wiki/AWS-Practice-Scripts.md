# AWS Practice Scripts

Hands-on Execute Shell scripts for practicing AWS operations directly in Jenkins.

## How to Use

1. Open Jenkins → New Item → Freestyle Project
2. Under **Build**, add **Execute Shell**
3. Copy/paste any script below
4. Click **Save** and **Build Now**

## Prerequisites

- AWS CLI installed on Jenkins server
- AWS credentials configured (via `aws configure` or IAM role)
- Jenkins user has permission to run AWS commands

```bash
# Verify AWS CLI works (run this first)
aws --version
aws sts get-caller-identity
```

## Scripts by Category

### EC2 Scripts (`jenkins-execute-shell-aws/ec2/`)

| Script | Description | Action |
|--------|-------------|--------|
| `list-instances.sh` | List all EC2 instances | Read-only |
| `start-stop-instances.sh` | Start/stop instances by tag | Destructive |
| `create-instance.sh` | Launch new EC2 instance | Creates resources |
| `create-snapshot.sh` | Create EBS snapshots | Creates resources |
| `manage-security-groups.sh` | Add/remove security group rules | Destructive |

### S3 Scripts (`jenkins-execute-shell-aws/s3/`)

| Script | Description | Action |
|--------|-------------|--------|
| `create-bucket.sh` | Create S3 bucket with encryption | Creates resources |
| `upload-download.sh` | Upload/download files to/from S3 | Modifies data |
| `sync-folder.sh` | Sync local folder to S3 | Modifies data |
| `manage-bucket-policy.sh` | Set bucket policies | Destructive |
| `manage-versioning.sh` | Enable/disable versioning | Modifies config |

### ECS/EKS Scripts (`jenkins-execute-shell-aws/ecs-eks/`)

| Script | Description | Action |
|--------|-------------|--------|
| `ecs-deploy.sh` | Deploy to ECS Fargate | Updates service |
| `ecs-service-status.sh` | Check ECS service health | Read-only |
| `eks-deploy.sh` | Deploy to EKS cluster | Updates deployment |

### Lambda Scripts (`jenkins-execute-shell-aws/lambda/`)

| Script | Description | Action |
|--------|-------------|--------|
| `deploy-lambda.sh` | Deploy Lambda function | Creates/updates |
| `invoke-lambda.sh` | Test Lambda invocation | Read-only |
| `manage-lambda-versions.sh` | Manage Lambda versions | Creates resources |
| `rollback-lambda.sh` | Rollback to previous version | Modifies config |

### RDS Scripts (`jenkins-execute-shell-aws/rds/`)

| Script | Description | Action |
|--------|-------------|--------|
| `create-snapshot.sh` | Create RDS snapshot | Creates resources |
| `restore-snapshot.sh` | Restore from snapshot | Creates resources |
| `rds-status.sh` | Check RDS status | Read-only |

### CloudWatch Scripts (`jenkins-execute-shell-aws/cloudwatch/`)

| Script | Description | Action |
|--------|-------------|--------|
| `get-metrics.sh` | Fetch CloudWatch metrics | Read-only |
| `create-alarm.sh` | Create CloudWatch alarm | Creates resources |
| `manage-logs.sh` | Search/export CloudWatch logs | Read-only |

### IAM Scripts (`jenkins-execute-shell-aws/iam/`)

| Script | Description | Action |
|--------|-------------|--------|
| `manage-iam-roles.sh` | Create/attach IAM roles | Creates resources |
| `audit-credentials.sh` | Security audit of IAM | Read-only |

### CodePipeline Scripts (`jenkins-execute-shell-aws/codepipeline/`)

| Script | Description | Action |
|--------|-------------|--------|
| `trigger-pipeline.sh` | Trigger CodePipeline execution | Triggers build |

### CloudFormation Scripts (`jenkins-execute-shell-aws/cloudformation/`)

| Script | Description | Action |
|--------|-------------|--------|
| `deploy-stack.sh` | Deploy CloudFormation stack | Creates/updates |
| `validate-template.sh` | Validate CF template | Read-only |

### General Scripts (`jenkins-execute-shell-aws/general/`)

| Script | Description | Action |
|--------|-------------|--------|
| `check-aws-costs.sh` | Check AWS costs | Read-only |
| `cleanup-unused-resources.sh` | Cleanup unused resources | Destructive |
| `send-deployment-notification.sh` | Send notifications | Creates events |

## Environment Variables

All scripts support environment variables for customization. Set these in Jenkins:

| Variable | Default | Description |
|----------|---------|-------------|
| `AWS_REGION` | `us-east-1` | AWS region |
| `BUILD_NUMBER` | Jenkins build # | Current build number |
| `ENVIRONMENT` | `staging` | Target environment |

## Safety Tips

- **Always test in non-production first**
- **Use `--dryrun`** when available
- **Set `DRY_RUN=true`** for destructive scripts
- **Review scripts before running** in production
- **Use IAM roles** instead of access keys
