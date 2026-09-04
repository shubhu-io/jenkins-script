# Installing Jenkins on Red Hat Enterprise Linux (RHEL) 8/9

## Prerequisites
- RHEL 8 or 9 server
- Root or sudo access
- At least 1 GB free disk space
- Open ports: 8080 (Jenkins), 50000 (agent connections)
- Active Red Hat subscription (for repos)

## Quick Install

```bash
chmod +x install-jenkins.sh
sudo ./install-jenkins.sh
```

## Manual Steps

### 1. Install Java (OpenJDK 17)

```bash
sudo dnf install -y java-17-openjdk java-17-openjdk-devel
sudo alternatives --set java /usr/lib/jvm/java-17-openjdk-*/bin/java
```

### 2. Add Jenkins Repository

```bash
sudo wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
```

### 3. Install Jenkins

```bash
sudo dnf install -y jenkins
```

### 4. Configure Firewall

```bash
sudo firewall-cmd --permanent --add-port=8080/tcp
sudo firewall-cmd --permanent --add-port=50000/tcp
sudo firewall-cmd --reload
```

### 5. Start Jenkins

```bash
sudo systemctl daemon-reload
sudo systemctl enable jenkins
sudo systemctl start jenkins
```

### 6. Get Initial Admin Password

```bash
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

## RHEL-Specific Notes

### SELinux
SELinux is enabled by default on RHEL. Jenkins may need these adjustments:

```bash
# Allow Jenkins to connect to network services
sudo setsebool -P httpd_can_network_connect 1

# If Jenkins needs to write to custom directories
sudo semanage fcontext -a -t jenkins_home_t "/opt/jenkins(/.*)?"
sudo restorecon -Rv /opt/jenkins

# Check SELinux denials
sudo ausearch -m avc -ts recent | grep jenkins
```

### Subscription Manager
If Jenkins repos fail, ensure your subscription includes the required channels:

```bash
sudo subscription-manager repos --enable rhel-7-server-extras-rpms
```

### Firewalld Zones
```bash
# Add Jenkins ports to the correct zone
sudo firewall-cmd --zone=public --add-port=8080/tcp --permanent
sudo firewall-cmd --zone=public --add-port=50000/tcp --permanent
sudo firewall-cmd --reload
```

## Post-Install Recommendations

- [Enable HTTPS with Nginx](../ssl/)
- [Configure GitHub Webhooks](../../github-webhook/)
- [Set up backup strategy](../../backup-restore/)
- [Apply security hardening](../../security/)
