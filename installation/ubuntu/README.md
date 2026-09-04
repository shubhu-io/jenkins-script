# Installing Jenkins on Ubuntu 22.04/24.04

## Prerequisites
- Ubuntu 22.04 or 24.04 LTS server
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
sudo apt update
sudo apt install -y openjdk-17-jdk
```

### 2. Add Jenkins Repository

```bash
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key | sudo tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null

echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null
```

### 3. Install Jenkins

```bash
sudo apt update
sudo apt install -y jenkins
```

### 4. Configure Firewall

```bash
sudo ufw allow 8080/tcp
sudo ufw allow 50000/tcp
sudo ufw reload
```

### 5. Start Jenkins

```bash
sudo systemctl enable jenkins
sudo systemctl start jenkins
```

### 6. Get Initial Admin Password

```bash
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

### 7. Complete Setup

Open `http://<YOUR_SERVER_IP>:8080` in your browser and follow the setup wizard.

## Ubuntu-Specific Notes

- **UFW Firewall:** Ubuntu uses `ufw` instead of `firewalld`
- **AppArmor:** Jenkins runs under AppArmor by default. If you need custom paths, you may need to update the profile:
  ```bash
  sudo ln -s /etc/apparmor.d/usr.sbin.jenkins /etc/apparmor.d/disable/
  sudo apparmor_parser -R /etc/apparmor.d/usr.sbin.jenkins
  ```
- **Systemd Overrides:** To customize Jenkins JVM options, create:
  ```bash
  sudo mkdir -p /etc/systemd/system/jenkins.service.d/
  sudo tee /etc/systemd/system/jenkins.service.d/override.conf <<EOF
  [Service]
  Environment="JENKINS_JAVA_OPTIONS=-Djava.awt.headless=true -Xmx2g -Xms512m"
  EOF
  sudo systemctl daemon-reload
  ```

## Post-Install Recommendations

- [Enable HTTPS with Nginx](../ssl/)
- [Configure GitHub Webhooks](../../github-webhook/)
- [Set up backup strategy](../../backup-restore/)
- [Apply security hardening](../../security/)
