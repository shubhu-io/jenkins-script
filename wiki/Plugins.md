# Plugin Management

Essential Jenkins plugins and management strategies.

## Essential Plugins

### Pipeline Plugins

| Plugin | Purpose |
|--------|---------|
| Pipeline | Core pipeline functionality |
| Blue Ocean | Modern pipeline UI |
| Pipeline Utility Steps | Helper functions |
| Pipeline: AWS Steps | AWS integration |

### Source Control

| Plugin | Purpose |
|--------|---------|
| Git | Git integration |
| GitHub | GitHub integration |
| GitHub Branch Source | Multibranch pipelines |
| Webhook Trigger | Automatic builds |

### Build Tools

| Plugin | Purpose |
|--------|---------|
| Maven Integration | Maven builds |
| Gradle | Gradle builds |
| Docker Pipeline | Docker integration |
| Kubernetes | K8s agents |

### Notification

| Plugin | Purpose |
|--------|---------|
| Slack Notification | Slack integration |
| Email Extension | Advanced email |
| AWS SNS | SNS notifications |

## Installing Plugins

### Via UI

1. Go to **Manage Jenkins** → **Plugins**
2. Click **Available plugins**
3. Search and select plugins
4. Click **Install**

### Via Script

```bash
# List installed plugins
jenkins-cli list-plugins

# Install plugin
jenkins-cli install-plugin -name pipeline -deploy

# Install from URL
jenkins-cli install-plugin -name workflow-aggregator \
    -deploy \
    -source https://updates.jenkins.io/latest
```

### Via Jenkinsfile

```groovy
// Install plugins at build time
pipeline {
    agent any
    
    tools {
        maven 'Maven-3.9'
        jdk 'JDK-17'
    }
    
    stages {
        stage('Build') {
            steps {
                sh 'mvn clean package'
            }
        }
    }
}
```

## Plugin Configuration

### Global Configuration

```groovy
// In Jenkinsfile, reference global config
pipeline {
    agent any
    
    environment {
        // Reference global tool installations
        MAVEN_HOME = tool 'Maven-3.9'
    }
    
    stages {
        stage('Build') {
            steps {
                sh "${MAVEN_HOME}/bin/mvn clean package"
            }
        }
    }
}
```

## Plugin Updates

```bash
# Check for updates
jenkins-cli list-plugins --output json | jq '.[].update'

# Update single plugin
jenkins-cli install-plugin -name pipeline -deploy -restart

# Update all plugins
jenkins-cli install-plugin -restart $(jenkins-cli list-plugins --output json | jq -r '.[].shortName')
```

## Troubleshooting Plugins

### Plugin Conflicts

```bash
# Check for dependency issues
jenkins-cli groovy = 'println Jenkins.instance.pluginManager.plugins.collect { it.shortName }.join("\n")'

# Disable problematic plugin
mv /var/lib/jenkins/plugins/problematic.jpi /var/lib/jenkins/plugins/problematic.jpi.disabled
```

### Plugin Cache

```bash
# Clear plugin cache
sudo rm -rf /var/lib/jenkins/plugins/*.jpi.tmp
sudo rm -rf /var/cache/jenkins/
sudo systemctl restart jenkins
```

## Best Practices

1. **Minimize plugins** — Only install what you need
2. **Pin versions** — Don't auto-update in production
3. **Test updates** — Update in staging first
4. **Document dependencies** — Keep a list of required plugins
5. **Monitor security** — Subscribe to security advisories
