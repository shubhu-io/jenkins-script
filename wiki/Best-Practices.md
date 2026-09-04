# Best Practices

Production-ready Jenkins patterns and conventions.

## Security

### Credentials Management

```groovy
// Use Jenkins credentials store, NOT hardcoded values
withCredentials([
    usernamePassword(credentialsId: 'aws-creds', usernameVariable: 'AWS_ACCESS_KEY', passwordVariable: 'AWS_SECRET_KEY')
]) {
    sh 'aws configure set aws_access_key_id $AWS_ACCESS_KEY'
}
```

### Pipeline Security

- Never log secrets
- Use `@NonCPS` for sensitive operations
- Restrict script console access
- Use Pipeline Syntax Generator for safe scripts

## Pipeline Design

### Declarative Over Scripted

```groovy
// PREFERRED: Declarative
pipeline {
    agent any
    stages { /* ... */ }
}

// AVOID when possible: Scripted
node {
    stage('Build') { /* ... */ }
}
```

### Environment Variables

```groovy
environment {
    // Use Jenkins-provided
    BUILD_ID = "${env.BUILD_ID}"
    
    // Use credentials
    AWS_CREDS = credentials('aws-credentials')
    
    // Custom
    APP_VERSION = readMavenPom().version
}
```

### Parallel Execution

```groovy
stage('Tests') {
    parallel {
        stage('Unit') { steps { sh 'make test-unit' } }
        stage('Integration') { steps { sh 'make test-integration' } }
        stage('E2E') { steps { sh 'make test-e2e' } }
    }
}
```

## Error Handling

### Post Actions

```groovy
post {
    always {
        // Clean workspace
        cleanWs()
    }
    success {
        // Notify success
        slackSend channel: '#deployments', message: "✅ ${env.JOB_NAME} succeeded"
    }
    failure {
        // Notify failure
        slackSend channel: '#deployments', message: "❌ ${env.JOB_NAME} failed"
    }
    unstable {
        // Handle test failures
    }
}
```

### Retry Logic

```groovy
stage('Deploy') {
    steps {
        retry(3) {
            sh 'make deploy'
        }
    }
}
```

### Timeout

```groovy
stage('Build') {
    steps {
        timeout(time: 30, unit: 'MINUTES') {
            sh 'make build'
        }
    }
}
```

## Code Organization

### Shared Libraries

```groovy
// vars/notifySlack.groovy
def call(String message, String channel = '#general') {
    slackSend channel: channel, message: message
}

// In Jenkinsfile
@Library('my-shared-library') _
notifySlack("Deploy complete!")
```

### Modular Pipelines

```groovy
// Jenkinsfile
@Library('my-shared-library') _

pipeline {
    stages {
        stage('Build') { steps { buildApp() } }
        stage('Test') { steps { testApp() } }
        stage('Deploy') { steps { deployApp() } }
    }
}
```

## Monitoring

### Build Metrics

```groovy
// Track build duration
def startTime = currentBuild.startTimeInMillis

post {
    always {
        def duration = currentBuild.durationInMillis
        echo "Build took ${duration / 1000} seconds"
    }
}
```

### Notification Channels

| Channel | When to Use |
|---------|-------------|
| Slack | Real-time team notifications |
| Email | Build reports |
| SNS | AWS integrations |
| Webhook | External systems |

## File Conventions

### Shell Scripts

```bash
#!/usr/bin/env bash
set -euo pipefail

# Use descriptive variable names
DEPLOYMENT_ENV="${DEPLOYMENT_ENV:-staging}"
REGION="${AWS_REGION:-us-east-1}"

# Always check prerequisites
command -v aws >/dev/null 2>&1 || { echo "AWS CLI required"; exit 1; }
```

### Jenkinsfile

```groovy
// Use descriptive stage names
stage('Build Application') {
    steps {
        // Use consistent variable naming
        script {
            env.IMAGE_TAG = "${env.BUILD_NUMBER}"
        }
    }
}
```

## See Also

- [Pipeline Basics](Pipeline-Basics) — Syntax reference
- [Troubleshooting](Troubleshooting) — Common issues
- [AWS Practice Scripts](AWS-Practice-Scripts) — Shell examples
