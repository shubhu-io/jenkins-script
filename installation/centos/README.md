# Installing Jenkins on CentOS/Rocky Linux/AlmaLinux

## Supported Versions
- CentOS Stream 9/10
- Rocky Linux 8/9
- AlmaLinux 8/9

## Quick Install

```bash
chmod +x install-jenkins.sh
sudo ./install-jenkins.sh
```

## Manual Steps

### 1. Install Java

```bash
sudo dnf install -y java-17-openjdk java-17-openjdk-devel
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
sudo systemctl enable jenkins
sudo systemctl start jenkins
```

### 6. Get Initial Admin Password

```bash
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

## CentOS/Rocky/Alma-Specific Notes

### SELinux
```bash
sudo setsebool -P httpd_can_network_connect 1
```

### EPEL Repository
If you need additional packages:
```bash
sudo dnf install -y epel-release
```

### Rocky/AlmaLinux 8
These are 1:1 RHEL clones and work identically to RHEL.
