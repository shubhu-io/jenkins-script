# Installing Jenkins on Windows Server

## Supported Versions
- Windows Server 2019
- Windows Server 2022
- Windows Server 2025

## Prerequisites
- Java 17 (OpenJDK or Oracle JDK)
- Administrator access
- Open ports: 8080 (Jenkins), 50000 (agent connections)

## Quick Install (PowerShell)

```powershell
.\install-jenkins.ps1
```

## Manual Steps

### 1. Install Java

Download and install OpenJDK 17 from [Adoptium](https://adoptium.net/) or use Chocolatey:

```powershell
choco install temurin17 -y
```

### 2. Download Jenkins

1. Go to https://www.jenkins.io/download/
2. Download the stable Windows installer (`.msi` or `.war`)
3. Run the installer

### 3. Install Jenkins (MSI)

1. Run `jenkins-*.msi`
2. Follow the installation wizard
3. Choose installation directory (default: `C:\Program Files\Jenkins`)
4. Select port (default: 8080)
5. Select Java path
6. Complete installation

### 4. Run Jenkins (WAR file)

```powershell
java -jar jenkins.war --httpPort=8080
```

### 5. Access Jenkins

Open `http://localhost:8080` in your browser.

## Windows-Specific Notes

### Running as a Windows Service
The MSI installer automatically creates a Windows service. Manage it via:

```powershell
# PowerShell
Get-Service jenkins
Start-Service jenkins
Stop-Service jenkins
Restart-Service jenkins
```

Or via `services.msc` GUI.

### Windows Firewall
```powershell
New-NetFirewallRule -DisplayName "Jenkins HTTP" -Direction Inbound -LocalPort 8080 -Protocol TCP -Action Allow
New-NetFirewallRule -DisplayName "Jenkins Agent" -Direction Inbound -LocalPort 50000 -Protocol TCP -Action Allow
```

### Jenkins Home Directory
Default: `C:\Program Files (x86)\Jenkins`
To change: Set `JENKINS_HOME` environment variable before installing.

### Java Options
Edit the Jenkins service properties or set:
```powershell
[System.Environment]::SetEnvironmentVariable("JAVA_OPTS", "-Xmx2g -Xms512m", "Machine")
```

### IIS Reverse Proxy
To use IIS as a reverse proxy with SSL:
1. Install URL Rewrite and ARR modules
2. Create a reverse proxy rule
3. Bind SSL certificate

### Docker on Windows
Jenkins can also run in Docker on Windows:
```powershell
docker run -d -p 8080:8080 -p 50000:50000 -v jenkins_home:/var/jenkins_home jenkins/jenkins:lts
```

## Troubleshooting

- **Service won't start:** Check Java is installed and in PATH
- **Port in use:** Change port with `--httpPort=8081`
- **Access denied:** Run PowerShell as Administrator
- **Java not found:** Set `JAVA_HOME` environment variable
