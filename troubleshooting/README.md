# Jenkins Troubleshooting Guide

## Common Issues & Fixes

### Jenkins Won't Start

| Symptom | Possible Cause | Solution |
|---------|---------------|----------|
| `Job for jenkins.service failed` | Java not found | Install JDK 17: `apt install openjdk-17-jdk` |
| `Address already in use` | Port 8080 occupied | Change port: `--httpPort=8081` |
| `Permission denied` | Wrong file ownership | `chown -R jenkins:jenkins /var/lib/jenkins` |
| `Out of memory` | Insufficient heap | Increase `JAVA_OPTS=-Xmx2g` |

```bash
# Check Jenkins status
systemctl status jenkins

# View detailed logs
journalctl -u jenkins -n 500 --no-pager

# Check for Java
java -version

# Check port availability
ss -tlnp | grep 8080
```

### Build Failures

#### "No such file or directory"
```bash
# Fix: Ensure build tools are installed and in PATH
which mvn gradle npm docker
echo $PATH
```

#### "Permission denied"
```bash
# Fix: Ensure Jenkins user has access
sudo usermod -aG docker jenkins    # For Docker
sudo chown -R jenkins:jenkins /opt/build-tools
```

#### "OutOfMemoryError: Java heap space"
```bash
# Fix: Increase JVM heap in Jenkins config
# /etc/default/jenkins or /etc/sysconfig/jenkins
JAVA_OPTS="-Djava.awt.headless=true -Xmx4g -Xms1g"
```

#### "Could not resolve dependencies"
```bash
# Fix: Check Maven/npm repository access
# Verify network connectivity from Jenkins server
curl -I https://repo.maven.apache.org/maven2/
curl -I https://registry.npmjs.org/
```

### Agent/Node Issues

#### Agent Offline
```bash
# Check agent connectivity
ping agent-hostname
ssh jenkins@agent-hostname "java -version"

# Restart agent service
ssh jenkins@agent-hostname "systemctl restart jenkins-agent"
```

#### JNLP Agent Won't Connect
```bash
# Check firewall
telnet jenkins-server 50000

# Verify agent secret
# Re-generate in Jenkins: Manage Jenkins > Nodes > <Agent> > Launch

# Check agent logs on remote machine
tail -f /var/log/jenkins-agent.log
```

### Plugin Issues

#### Plugin Install Fails
```bash
# Check plugin dependency conflicts
java -jar jenkins-cli.jar -s http://localhost:8080/ \
    list-plugins --output txt

# Install in safe mode
systemctl stop jenkins
java -jar jenkins.war --daemon=false
# Access at http://localhost:8080/safeRestart
```

#### Plugin Causes UI to Break
```bash
# Disable the plugin manually
cd $JENKINS_HOME/plugins/
mv problem-plugin.jpi problem-plugin.jpi.disabled
mv problem-plugin.jpi.bak problem-plugin.jpi.disabled  # if exists
systemctl start jenkins
```

### Performance Issues

#### Slow Builds
```bash
# Check Jenkins logs for GC pauses
grep "GC" /var/log/jenkins/jenkins.log | tail -20

# Monitor CPU/Memory
top -p $(pgrep -f jenkins)

# Check disk I/O
iotop -p $(pgrep -f java)
```

#### High Memory Usage
```bash
# Check JVM memory
jcmd $(pgrep -f jenkins) GC.heap_info

# Tune JVM settings
JAVA_OPTS="-Xmx4g -XX:MaxMetaspaceSize=1g -XX:+UseG1GC"
```

### Webhook Issues

#### GitHub Webhook Not Triggering
```bash
# Test webhook endpoint
curl -X POST http://jenkins:8080/github-webhook/ \
    -H "Content-Type: application/json" \
    -d '{"action":"opened"}'

# Check webhook delivery in GitHub
# Settings > Webhooks > Recent Deliveries
```

### Disk Space

#### Jenkins Home Full
```bash
# Check disk usage
du -sh $JENKINS_HOME/*
df -h /var/lib/jenkins

# Clean old builds
find $JENKINS_HOME/jobs -name "last*" -mtime +30 -exec rm -rf {} \;
find $JENKINS_HOME/jobs -name "[0-9]*" -type d -mtime +90 -exec rm -rf {} \;

# Clean workspace
find $JENKINS_HOME/workspace -name "@tmp" -type d -exec rm -rf {} \;
```

## Diagnostic Script

Run the diagnostic script to collect system info:

```bash
./diagnostic.sh
```

This generates a report with:
- Jenkins version and status
- System resource usage
- Plugin list
- Recent error logs
- Configuration info

## Getting Help

1. **Jenkins Logs:** `journalctl -u jenkins -f`
2. **System Log:** `http://localhost:8080/log`
3. **Script Console:** `http://localhost:8080/script`
4. **Safe Mode:** `http://localhost:8080/safeRestart`
5. **Community:** https://community.jenkins.io/
6. **Stack Overflow:** Tag `jenkins`

## Useful Groovy Scripts (Script Console)

### Check Jenkins Version
```groovy
println Jenkins.instance.version
```

### List All Jobs
```groovy
Jenkins.instance.getAllItems(Job.class).each { println it.fullName }
```

### Check Disk Usage
```groovy
def total = 0
Jenkins.instance.getAllItems(Job.class).each { job ->
    job.builds.each { build ->
        total += build.workspace?.length() ?: 0
    }
}
println "Total workspace size: ${total / 1024 / 1024} MB"
```

### Force Kill Stale Builds
```groovy
Jenkins.instance.computers.each { computer ->
    computer.executors.each { executor ->
        if (executor.isBusy()) {
            def build = executor.currentExecutable
            if (build && build.isBuilding()) {
                build.doStop()
                println "Stopped: ${build.fullDisplayName}"
            }
        }
    }
}
```
