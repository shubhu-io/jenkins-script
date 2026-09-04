#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Jenkins Installation Script for Windows Server
.DESCRIPTION
    Downloads and installs Jenkins LTS on Windows Server
.PARAMETER Port
    HTTP port for Jenkins (default: 8080)
.PARAMETER InstallDir
    Installation directory (default: C:\Program Files\Jenkins)
.EXAMPLE
    .\install-jenkins.ps1
    .\install-jenkins.ps1 -Port 8081 -InstallDir "D:\Jenkins"
#>

param(
    [int]$Port = 8080,
    [string]$InstallDir = "C:\Program Files\Jenkins"
)

$ErrorActionPreference = "Stop"

# Configuration
$JENKINS_URL = "https://www.jenkins.io/download/stable/latest/win/jenkins.msi"
$JENKINS_WAR_URL = "https://www.jenkins.io/download/stable/latest/jenkins.war"
$JENKINS_HOME = "$env:USERPROFILE\.jenkins"
$DOWNLOAD_DIR = "$env:TEMP\jenkins-install"

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $color = switch ($Level) {
        "INFO" { "Green" }
        "WARN" { "Yellow" }
        "ERROR" { "Red" }
        default { "White" }
    }
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $color
}

function Test-JavaInstalled {
    Write-Log "Checking Java installation..."
    try {
        $javaVersion = java -version 2>&1 | Select-Object -First 1
        if ($javaVersion -match "version") {
            Write-Log "Java found: $javaVersion"
            return $true
        }
    } catch {
        Write-Log "Java not found" "WARN"
    }
    return $false
}

function Install-Java {
    Write-Log "Installing Java via Chocolatey..."
    if (Get-Command choco -ErrorAction SilentlyContinue) {
        choco install temurin17 -y
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
    } else {
        Write-Log "Chocolatey not found. Please install Java 17 manually from https://adoptium.net/" "ERROR"
        exit 1
    }
}

function Download-JenkinsMSI {
    Write-Log "Downloading Jenkins MSI installer..."
    New-Item -ItemType Directory -Path $DOWNLOAD_DIR -Force | Out-Null

    $msiPath = "$DOWNLOAD_DIR\jenkins.msi"
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $JENKINS_URL -OutFile $msiPath -UseBasicParsing
        Write-Log "Downloaded: $msiPath"
        return $msiPath
    } catch {
        Write-Log "Failed to download MSI: $_" "ERROR"
        return $null
    }
}

function Download-JenkinsWAR {
    Write-Log "Downloading Jenkins WAR file..."
    New-Item -ItemType Directory -Path $DOWNLOAD_DIR -Force | Out-Null

    $warPath = "$DOWNLOAD_DIR\jenkins.war"
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $JENKINS_WAR_URL -OutFile $warPath -UseBasicParsing
        Write-Log "Downloaded: $warPath"
        return $warPath
    } catch {
        Write-Log "Failed to download WAR: $_" "ERROR"
        return $null
    }
}

function Install-JenkinsMSI {
    param([string]$MsiPath)

    Write-Log "Installing Jenkins via MSI..."
    $logFile = "$DOWNLOAD_DIR\jenkins-install.log"

    $msiArgs = @(
        "/i", $MsiPath,
        "/L*V", $logFile,
        "/qn",
        "INSTALLDIR=`"$InstallDir`"",
        "PORT=$Port",
        "JENKINS_HOME=`"$JENKINS_HOME`""
    )

    $process = Start-Process -FilePath "msiexec.exe" -ArgumentList $msiArgs -Wait -PassThru -NoNewWindow

    if ($process.ExitCode -eq 0) {
        Write-Log "Jenkins MSI installed successfully"
        return $true
    } else {
        Write-Log "MSI installation failed with exit code $($process.ExitCode)" "ERROR"
        Write-Log "Check log: $logFile" "ERROR"
        return $false
    }
}

function Configure-Firewall {
    Write-Log "Configuring Windows Firewall..."
    try {
        New-NetFirewallRule -DisplayName "Jenkins HTTP" -Direction Inbound -LocalPort $Port -Protocol TCP -Action Allow -ErrorAction SilentlyContinue
        New-NetFirewallRule -DisplayName "Jenkins Agent" -Direction Inbound -LocalPort 50000 -Protocol TCP -Action Allow -ErrorAction SilentlyContinue
        Write-Log "Firewall rules configured"
    } catch {
        Write-Log "Could not configure firewall: $_" "WARN"
    }
}

function Start-JenkinsService {
    Write-Log "Starting Jenkins service..."
    try {
        Start-Service -Name "Jenkins" -ErrorAction Stop
        Write-Log "Jenkins service started"
    } catch {
        Write-Log "Could not start Jenkins service: $_" "WARN"
        Write-Log "You may need to start Jenkins manually" "WARN"
    }
}

function Get-InitialPassword {
    $passwordFile = "$JENKINS_HOME\secrets\initialAdminPassword"
    if (Test-Path $passwordFile) {
        return Get-Content $passwordFile
    }
    return "N/A (check $passwordFile)"
}

function Print-Summary {
    $password = Get-InitialPassword
    $serverIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notlike "*Loopback*" } | Select-Object -First 1).IPAddress

    Write-Host ""
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "  Jenkins Installation Complete!" -ForegroundColor Green
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  URL:          http://${serverIP}:${Port}"
    Write-Host "  Admin Pass:   $password"
    Write-Host "  Config Dir:   $JENKINS_HOME"
    Write-Host "  Install Dir:  $InstallDir"
    Write-Host "  Service:      Get-Service Jenkins"
    Write-Host ""
    Write-Host "  Next steps:"
    Write-Host "    1. Open the URL in your browser"
    Write-Host "    2. Enter the admin password"
    Write-Host "    3. Install suggested plugins"
    Write-Host "    4. Create an admin user"
    Write-Host ""
    Write-Host "============================================" -ForegroundColor Cyan
}

# Main execution
try {
    Write-Log "Starting Jenkins installation on Windows Server..."
    Write-Log "Port: $Port, Install Dir: $InstallDir"

    # Check/install Java
    if (-not (Test-JavaInstalled)) {
        Install-Java
    }

    # Download and install Jenkins
    $msiPath = Download-JenkinsMSI
    if ($msiPath) {
        Install-JenkinsMSI -MsiPath $msiPath
    } else {
        Write-Log "MSI download failed, trying WAR method..." "WARN"
        $warPath = Download-JenkinsWAR
        if ($warPath) {
            Write-Log "To run manually: java -jar `"$warPath`" --httpPort=$Port"
        }
    }

    # Configure firewall
    Configure-Firewall

    # Start service
    Start-JenkinsService

    # Summary
    Print-Summary

} catch {
    Write-Log "Installation failed: $_" "ERROR"
    exit 1
}
