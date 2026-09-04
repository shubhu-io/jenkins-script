# Installing Jenkins on Debian

## Supported Versions
- Debian 11 (Bullseye)
- Debian 12 (Bookworm)
- Debian 13 (Trixie)

## Quick Install

```bash
chmod +x install-jenkins.sh
sudo ./install-jenkins.sh
```

## Manual Steps

### 1. Install Java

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
sudo apt install -y ufw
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

## Debian-Specific Notes

- Debian uses `apt` instead of `yum/dnf`
- UFW is the default firewall
- AppArmor may restrict Jenkins — see Ubuntu notes for details
