# Installing Jenkins on SUSE/openSUSE

## Supported Versions
- openSUSE Leap 15.x
- SUSE Linux Enterprise Server (SLES) 15

## Quick Install

```bash
chmod +x install-jenkins.sh
sudo ./install-jenkins.sh
```

## Manual Steps

### 1. Install Java

```bash
sudo zypper install -y java-17-openjdk java-17-openjdk-devel
```

### 2. Add Jenkins Repository

```bash
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
sudo zypper addrepo https://pkg.jenkins.io/redhat-stable/jenkins.repo
sudo zypper refresh
```

### 3. Install Jenkins

```bash
sudo zypper install -y jenkins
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

## SUSE-Specific Notes

- Uses `zypper` as package manager
- AppArmor is enabled by default (not SELinux)
- If AppArmor blocks Jenkins:
  ```bash
  sudo aa-complain /usr/sbin/jenkins
  ```
