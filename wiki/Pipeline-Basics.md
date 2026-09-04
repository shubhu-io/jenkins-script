# Jenkins Pipeline Basics

Introduction to Jenkins Pipeline as Code using Jenkinsfile.

## Pipeline Types

### Declarative Pipeline (Recommended)

```groovy
pipeline {
    agent any
    
    stages {
        stage('Build') {
            steps {
                echo 'Building...'
                sh 'make build'
            }
        }
        stage('Test') {
            steps {
                echo 'Testing...'
                sh 'make test'
            }
        }
        stage('Deploy') {
            steps {
                echo 'Deploying...'
                sh 'make deploy'
            }
        }
    }
    
    post {
        always {
            echo 'Pipeline completed'
        }
        success {
            echo 'Build succeeded!'
        }
        failure {
            echo 'Build failed!'
        }
    }
}
```

### Scripted Pipeline

```groovy
node {
    try {
        stage('Build') {
            echo 'Building...'
            sh 'make build'
        }
        
        stage('Test') {
            echo 'Testing...'
            sh 'make test'
        }
        
        stage('Deploy') {
            echo 'Deploying...'
            sh 'make deploy'
        }
    } catch (e) {
        currentBuild.result = 'FAILURE'
        throw e
    } finally {
        echo 'Pipeline completed'
    }
}
```

## Key Concepts

| Concept | Description |
|---------|-------------|
| `agent` | Where the pipeline runs (any, label, docker) |
| `stage` | A logical division of the pipeline |
| `steps` | Actions performed in a stage |
| `post` | Actions after pipeline completion |
| `environment` | Environment variables |
| `parameters` | Build parameters |
| `triggers` | Automatic build triggers |

## Common Pipeline Patterns

### Parallel Execution

```groovy
stage('Tests') {
    parallel {
        stage('Unit Tests') {
            steps {
                sh 'make test-unit'
            }
        }
        stage('Integration Tests') {
            steps {
                sh 'make test-integration'
            }
        }
    }
}
```

### Conditional Execution

```groovy
stage('Deploy to Production') {
    when {
        branch 'main'
    }
    steps {
        sh 'make deploy-prod'
    }
}
```

### Environment Variables

```groovy
environment {
    APP_NAME = 'myapp'
    VERSION = readMavenPom().version
    CREDENTIALS = credentials('my-credentials')
}
```

## See Also

- [Pipeline Examples](Pipelines) — Complete real-world examples
- [AWS Practice Scripts](AWS-Practice-Scripts) — Execute Shell commands
