# Jenkins Execute Shell Practice Scripts — AWS Cloud

Hands-on shell commands you can paste directly into Jenkins **Execute Shell** build steps to practice AWS operations.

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

### EC2 (`ec2/`)
| Script | Description |
|--------|-------------|
| `list-instances.sh` | List all EC2 instances |
| `start-stop-instances.sh` | Start/stop instances by tag |
| `create-instance.sh` | Launch a new EC2 instance |
| `create-snapshot.sh` | Create EBS snapshots |
| `manage-security-groups.sh` | Add/remove security group rules |

### S3 (`s3/`)
| Script | Description |
|--------|-------------|
| `create-bucket.sh` | Create S3 bucket |
| `upload-download.sh` | Upload/download files |
| `sync-folder.sh` | Sync local folder to S3 |
| `manage-bucket-policy.sh` | Set bucket policies |
| `manage-versioning.sh` | Enable versioning |

### ECS/EKS (`ecs-eks/`)
| Script | Description |
|--------|-------------|
| `ecs-deploy.sh` | Deploy to ECS Fargate |
| `ecs-service-status.sh` | Check ECS service health |
| `eks-deploy.sh` | Deploy to EKS cluster |
| `eks-manage-pods.sh` | Manage K8s pods |

### Lambda (`lambda/`)
| Script | Description |
|--------|-------------|
| `deploy-lambda.sh` | Deploy Lambda function |
| `invoke-lambda.sh` | Test Lambda invocation |
| `manage-lambda-config.sh` | Update Lambda configuration |
| `lambda-versions.sh` | Manage Lambda versions |

### RDS (`rds/`)
| Script | Description |
|--------|-------------|
| `rds-snapshot.sh` | Create RDS snapshots |
| `rds-restore.sh` | Restore from snapshot |
| `rds-status.sh` | Check RDS status |
| `rds-params.sh` | Modify parameter groups |

### CloudWatch (`cloudwatch/`)
| Script | Description |
|--------|-------------|
| `create-alarms.sh` | Create CloudWatch alarms |
| `get-logs.sh` | Fetch CloudWatch logs |
| `put-metrics.sh` | Publish custom metrics |
| `manage-dashboard.sh` | Create dashboards |

### IAM (`iam/`)
| Script | Description |
|--------|-------------|
| `create-user.sh` | Create IAM user |
| `manage-roles.sh` | Create/attach roles |
| `list-policies.sh` | List managed policies |
| `rotate-keys.sh` | Rotate access keys |

### CodePipeline (`codepipeline/`)
| Script | Description |
|--------|-------------|
| `start-pipeline.sh` | Trigger CodePipeline |
| `pipeline-status.sh` | Check pipeline status |
| `manage-artifacts.sh` | Manage pipeline artifacts |

### CloudFormation (`cloudformation/`)
| Script | Description |
|--------|-------------|
| `create-stack.sh` | Create CF stack |
| `update-stack.sh` | Update CF stack |
| `delete-stack.sh` | Delete CF stack |
| `stack-status.sh` | Check stack status |

### General (`general/`)
| Script | Description |
|--------|-------------|
| `aws-info.sh` | AWS environment info |
| `cost-report.sh` | Basic cost estimation |
| `cleanup-resources.sh` | Cleanup unused resources |
| `backup-to-s3.sh` | Backup files to S3 |

## Tips

- **Always use `set -e`** to stop on errors
- **Use `--output text`** for cleaner output in Jenkins console
- **Use `--query`** with JMESPath to filter output
- **Set environment variables** in Jenkins for reusable values:
  ```
  AWS_REGION=us-east-1
  ENVIRONMENT=staging
  ```
