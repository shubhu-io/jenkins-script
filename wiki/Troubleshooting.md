# Troubleshooting

Common Jenkins issues and solutions.

## Installation Issues

### Jenkins Won't Start

**Symptom:** Service fails to start after installation

```bash
# Check service status
sudo systemctl status jenkins

# Check logs
sudo journalctl -u jenkins -n 100

# Check if port 8080 is in use
sudo lsof -i :8080
```

**Solutions:**
1. Check Java version: `java -version` (need Java 11+)
2. Check file permissions on `/var/lib/jenkins`
3. Verify Jenkins user exists: `id jenkins`

### Port Already in Use

```bash
# Find process using port 8080
sudo netstat -tlnp | grep 8080

# Kill the process or change Jenkins port
sudo sed -i 's/HTTP_PORT=8080/HTTP_PORT=8081/' /etc/default/jenkins
sudo systemctl restart jenkins
```

## Build Issues

### Pipeline Syntax Errors

**Symptom:** `Errors encountered validating Jenkinsfile`

```bash
# Validate Jenkinsfile syntax
jenkins-cli declarative-linter < Jenkinsfile

# Or use Pipeline Linter online
# https://www.jenkins.io/doc/book/pipeline/syntax/#declarative-linter
```

### Agent Connection Issues

**Symptom:** Agent shows "disconnected"

```bash
# On agent machine
sudo systemctl status jenkins-agent

# Check agent logs
tail -f /var/log/jenkins-agent.log

# Verify agent can reach master
curl -I http://jenkins-master:8080
```

### Plugin Installation Failures

```bash
# Check plugin dependencies
jenkins-cli list-plugins

# Force reinstall plugin
jenkins-cli install-plugin -name pipeline -deploy

# Clear plugin cache
sudo rm -rf /var/lib/jenkins/plugins/*.jpi.tmp
sudo systemctl restart jenkins
```

## Permission Issues

### Admin Access Lost

```bash
# Reset admin password
sudo cat /var/lib/jenkins/secrets/initialAdminPassword

# Or create new admin user
sudo java -jar jenkins-cli.jar \
    -s http://localhost:8080/ \
    -auth admin:password \
    groovy = << 'EOF'
import jenkins.model.*
import hudson.security.*

def instance = Jenkins.getInstance()
def hudsonRealm = new HudsonPrivateSecurityRealm(false)
hudsonRealm.createAccount("admin", "newpassword")
instance.setSecurityRealm(hudsonRealm)
instance.save()
EOF
```

### Workspace Permission Denied

```bash
# Fix workspace permissions
sudo chown -R jenkins:jenkins /var/lib/jenkins/workspace/

# Or run Jenkins as different user
sudo sed -i 's/JENKINS_USER=.*/JENKINS_USER=youruser/' /etc/default/jenkins
```

## Performance Issues

### Build Queue Full

```groovy
// Add to Jenkinsfile
pipeline {
    agent { label 'high-memory' }
    // ...
}
```

### Memory Issues

```bash
# Increase JVM memory
sudo sed -i 's/-Xmx.*/-Xmx2g/' /etc/default/jenkins
sudo systemctl restart jenkins

# Monitor memory
jenkins-cli groovy = 'println Runtime.runtime.freeMemory()'
```

## Pipeline Issues

### Credential Not Found

```groovy
// Ensure credentials are in correct scope
withCredentials([string(credentialsId: 'my-token', variable: 'TOKEN')]) {
    sh 'echo $TOKEN'
}
```

### Checkout Failures

```groovy
// Add retry logic
stage('Checkout') {
    steps {
        retry(3) {
            checkout([
                $class: 'GitSCM',
                branches: [[name: '*/main']],
                userRemoteConfigs: [[
                    url: 'https://github.com/user/repo.git',
                    credentialsId: 'github-credentials'
                ]]
            ])
        }
    }
}
```

## Getting Help

1. Check Jenkins logs: `/var/log/jenkins/jenkins.log`
2. Visit [Jenkins Documentation](https://www.jenkins.io/doc/)
3. Search [Jenkins JIRA](https://issues.jenkins.io/)
4. Ask on [Jenkins Mailing Lists](https://www.jenkins.io/mailing-lists/)
