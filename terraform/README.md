# Jenkins + Terraform Pipeline

## Overview

Full-featured Terraform pipeline with validate → plan → approve → apply → drift detection.

## Files

| File | Description |
|------|-------------|
| `Jenkinsfile.terraform` | Complete CI/CD pipeline for Terraform |
| `backend.tf.example` | S3 + DynamoDB remote state backend |
| `variables.tf.example` | Example variables with validation |
| `main.tf.example` | Example infrastructure (VPC, ECS, RDS) |
| `terraform-apply.sh` | Wrapper: init, plan, apply |
| `terraform-destroy.sh` | Safe destroy with confirmation |
| `drift-detection.sh` | Scheduled drift detection + alerting |

## Remote State Backend

See `backend.tf.example` for S3 + DynamoDB configuration.

### Setup Remote State

```bash
# Create S3 bucket and DynamoDB table
aws s3api create-bucket \
    --bucket my-terraform-state \
    --region us-east-1

aws s3api put-bucket-versioning \
    --bucket my-terraform-state \
    --versioning-configuration Status=Enabled

aws dynamodb create-table \
    --table-name terraform-state-lock \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST
```

## Pipeline Stages

1. **Checkout** — Clone Terraform code from Git
2. **Validate** — `terraform validate`
3. **Lint** — `tflint` and `tfsec` security scanning
4. **Plan** — `terraform plan` and save plan file
5. **Review** — Manual approval gate (for production)
6. **Apply** — `terraform apply` with saved plan
7. **Drift Detection** — Scheduled check for configuration drift

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `TF_WORKSPACE` | Terraform workspace | `default` |
| `TF_STATE_BUCKET` | S3 bucket for state | — |
| `TF_LOCK_TABLE` | DynamoDB table for locks | — |
| `SLACK_WEBHOOK` | Slack notification URL | — |

## Workspaces

Use Terraform workspaces for environment isolation:

```bash
terraform workspace new staging
terraform workspace new production
terraform workspace select staging
```

## Drift Detection

Run `drift-detection.sh` on a schedule:

```bash
# Cron: every 6 hours
0 */6 * * * /opt/jenkins/scripts/drift-detection.sh --slack-webhook https://hooks.slack.com/...
```

## Best Practices

1. **Always use remote state** with locking
2. **Never apply without plan review** in production
3. **Use workspaces** for environment isolation
4. **Tag all resources** for cost allocation
5. **Run drift detection** regularly
6. **Use modules** for reusable infrastructure
7. **Pin provider versions** in `required_providers`
