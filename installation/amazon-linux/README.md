# Installing Jenkins on Amazon Linux 2/2023

## Prerequisites
- Amazon Linux 2 or Amazon Linux 2023 EC2 instance (t3.medium minimum recommended)
- Root or sudo access
- At least 1 GB free disk space
- Open ports: 8080 (Jenkins), 50000 (agent connections)

## Quick Install

Run the automated setup script:

```bash
chmod +x install-jenkins.sh
sudo ./install-jenkins.sh
```

## Manual Steps

### 1. Install Java (OpenJDK 17)

```bash
# Amazon Linux 2023
sudo dnf install -y java-17-openjdk java-17-openjdk-devel

# Amazon Linux 2
sudo yum install -y java-17-openjdk java-17-openjdk-devel

sudo alternatives --set java /usr/lib/jvm/java-17-openjdk-*/bin/java
```

### 2. Add Jenkins Repository

```bash
sudo wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
```

### 3. Install Jenkins

```bash
# Amazon Linux 2023
sudo dnf install -y jenkins

# Amazon Linux 2
sudo yum install -y jenkins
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

### 7. Complete Setup

Open `http://<YOUR_SERVER_IP>:8080` in your browser and follow the setup wizard.

## Amazon Linux 2023 Specific Notes

- SELinux may block Jenkins. If so:
  ```bash
  sudo setsebool -P httpd_can_network_connect 1
  ```
- For IAM roles integration with AWS services, install the AWS CLI first:
  ```bash
  sudo dnf install -y awscli
  ```

## Post-Install Recommendations

- [Enable HTTPS with Nginx](../ssl/)
- [Configure GitHub Webhooks](../../github-webhook/)
- [Set up backup strategy](../../backup-restore/)
- [Apply security hardening](../../security/)
