# Jenkins + AWS Integration

## Overview

Pipeline examples and scripts for deploying to AWS services using Jenkins.

## Services Covered

| Service | Pipeline | Description |
|---------|----------|-------------|
| **ECR** | `Jenkinsfile.ecr` | Build and push Docker images to ECR |
| **ECS** | `Jenkinsfile.ecs` | Deploy to ECS Fargate/EC2 with rolling updates |
| **EKS** | `Jenkinsfile.eks` | Deploy to EKS using kubectl/Helm |
| **S3/CloudFront** | `Jenkinsfile.s3-cloudfront` | Deploy static assets and invalidate cache |
| **Lambda** | `Jenkinsfile.lambda` | Package and deploy Lambda functions |
| **RDS** | `Jenkinsfile.rds-migration` | Run database migrations before deploy |
| **CloudFormation** | `Jenkinsfile.cloudformation` | Infrastructure as Code deployment |

## Prerequisites

### AWS Credentials in Jenkins

1. Install the **AWS Credentials** plugin
2. Go to **Manage Jenkins > Credentials > System > Global credentials**
3. Add **AWS Credentials**:
   - **Access Key ID:** `AKIA...`
   - **Secret Access Key:** `wJal...`
   - **Credentials ID:** `aws-credentials`

### IAM Permissions

Minimum IAM policy for Jenkins:

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "ecr:GetAuthorizationToken",
                "ecr:BatchCheckLayerAvailability",
                "ecr:GetDownloadUrlForLayer",
                "ecr:BatchGetImage",
                "ecr:PutImage",
                "ecr:InitiateLayerUpload",
                "ecr:UploadLayerPart",
                "ecr:CompleteLayerUpload"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "ecs:DescribeServices",
                "ecs:UpdateService",
                "ecs:DescribeTaskDefinition",
                "ecs:RegisterTaskDefinition"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "eks:DescribeCluster",
                "eks:ListClusters"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "s3:PutObject",
                "s3:GetObject",
                "s3:DeleteObject",
                "s3:ListBucket"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "cloudfront:CreateInvalidation"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "lambda:UpdateFunctionCode",
                "lambda:UpdateFunctionConfiguration",
                "lambda:InvokeFunction"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "cloudformation:*"
            ],
            "Resource": "*"
        }
    ]
}
```

### AWS CLI on Jenkins Server

```bash
# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configure (if not using IAM roles)
aws configure
```

## Environment Variables

Set these in Jenkins or pass as build parameters:

| Variable | Description | Example |
|----------|-------------|---------|
| `AWS_REGION` | AWS region | `us-east-1` |
| `ECR_REPO_URI` | ECR repository URI | `123456789.dkr.ecr.us-east-1.amazonaws.com/myapp` |
| `ECS_CLUSTER` | ECS cluster name | `production` |
| `ECS_SERVICE` | ECS service name | `myapp-service` |
| `EKS_CLUSTER` | EKS cluster name | `eks-production` |
| `S3_BUCKET` | S3 bucket name | `myapp-static-assets` |
| `CLOUDFRONT_ID` | CloudFront distribution ID | `E1234567890ABC` |
| `LAMBDA_FUNCTION` | Lambda function name | `myapp-api` |
| `RDS_ENDPOINT` | RDS endpoint | `mydb.xxxx.us-east-1.rds.amazonaws.com` |

## Best Practices

1. **Use IAM Roles** when running on EC2 — avoid hardcoding credentials
2. **Use OIDC** for GitHub Actions cross-account access
3. **Scan images** with Amazon Inspector or Trivy before pushing
4. **Tag everything** — use consistent tags for cost allocation
5. **Use VPC endpoints** for S3/ECR to avoid NAT Gateway costs
6. **Enable encryption** at rest and in transit
