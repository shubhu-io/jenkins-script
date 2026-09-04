# Terraform Pipelines

Jenkins pipelines for infrastructure-as-code with Terraform.

## Pipeline Structure

```
terraform/
├── Jenkinsfile                 # Main pipeline
├── backend.tf                  # Remote state config
├── drift-detection-pipeline.jenkinsfile  # Drift detection
├── destroy-pipeline.jenkinsfile          # Resource cleanup
├── scripts/
│   ├── apply.sh                # Apply changes
│   └── destroy.sh              # Destroy resources
├── modules/                    # Reusable modules
├── environments/
│   ├── dev/                    # Development
│   ├── staging/                # Staging
│   └── prod/                   # Production
```

## Main Pipeline

```groovy
pipeline {
    agent any
    
    environment {
        TF_DIR = 'environments/dev'
    }
    
    stages {
        stage('Init') {
            steps {
                dir("${TF_DIR}") {
                    sh 'terraform init'
                }
            }
        }
        
        stage('Plan') {
            steps {
                dir("${TF_DIR}") {
                    sh 'terraform plan -out=tfplan'
                }
            }
        }
        
        stage('Apply') {
            when { branch 'main' }
            steps {
                dir("${TF_DIR}") {
                    sh 'terraform apply -auto-approve tfplan'
                }
            }
        }
    }
}
```

## Drift Detection

The drift detection pipeline runs on a schedule to detect infrastructure changes:

```groovy
stage('Drift Detection') {
    steps {
        dir("${TF_DIR}") {
            sh 'terraform plan -detailed-exitcode'
        }
    }
    post {
        failure {
            // Exit code 2 means drift detected
            script {
                if (currentBuild.result == 'FAILURE') {
                    // Send notification about drift
                }
            }
        }
    }
}
```

## Best Practices

1. **Use remote state** — Never store state locally in CI/CD
2. **Lock state** — Use DynamoDB state locking
3. **Plan before apply** — Always review the plan
4. **Use workspaces** — Separate environments
5. **Tag everything** — Track which pipeline created resources

## See Also

- [Pipeline Basics](Pipeline-Basics) — Jenkinsfile syntax
- [AWS Practice Scripts](AWS-Practice-Scripts) — AWS CLI commands
