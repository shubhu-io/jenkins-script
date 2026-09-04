# Jenkins Pipeline Guide

## Pipeline Types

### Declarative Pipeline
Simpler, more readable syntax with strict structure. Best for most use cases.

### Scripted Pipeline
More flexible Groovy-based syntax. Use when you need complex logic.

## Key Concepts

| Concept | Description |
|---------|-------------|
| `agent` | Where the pipeline runs (any, label, docker, kubernetes) |
| `stages` | Sequential steps in the pipeline |
| `steps` | Individual tasks within a stage |
| `post` | Actions after pipeline completion (always, success, failure) |
| `environment` | Environment variables for the pipeline |
| `credentials` | Secret injection into the pipeline |
| `parallel` | Run stages concurrently |

## Files in This Directory

| File | Description |
|------|-------------|
| `Jenkinsfile.declarative` | Full declarative pipeline with build, test, deploy, notify |
| `Jenkinsfile.scripted` | Same pipeline in scripted syntax |
| `Jenkinsfile.multibranch` | Multibranch pipeline with PR support |
| `Jenkinsfile.parallel` | Parallel execution of test suites |
| `vars/checkoutAndBuild.groovy` | Shared library function example |

## Declarative vs Scripted

```groovy
// Declarative
pipeline {
    agent any
    stages {
        stage('Build') {
            steps {
                sh 'make build'
            }
        }
    }
}

// Scripted
node {
    stage('Build') {
        sh 'make build'
    }
}
```

## Common Patterns

### Conditional Execution
```groovy
stage('Deploy') {
    when {
        branch 'main'
    }
    steps {
        sh './deploy.sh'
    }
}
```

### Retry on Failure
```groovy
stage('Flaky Test') {
    steps {
        retry(3) {
            sh './run-flaky-test.sh'
        }
    }
}
```

### Timeout
```groovy
stage('Long Build') {
    steps {
        timeout(time: 30, unit: 'MINUTES') {
            sh './build.sh'
        }
    }
}
```

### Input Gate
```groovy
stage('Approve') {
    steps {
        input message: 'Deploy to production?'
    }
}
```

## Best Practices

1. Store `Jenkinsfile` in version control alongside your code
2. Use declarative pipelines unless you need complex logic
3. Use `post` blocks for cleanup and notifications
4. Avoid storing secrets in the Jenkinsfile — use credentials
5. Use `timestamps()` in options for better log readability
6. Label agents properly for routing
7. Use shared libraries for reusable code across projects

## Useful Resources

- [Jenkins Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [Pipeline Steps Reference](https://www.jenkins.io/doc/pipeline/steps/)
- [Shared Libraries](https://www.jenkins.io/doc/book/pipeline/shared-libraries/)
