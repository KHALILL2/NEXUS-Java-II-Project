<#
.SYNOPSIS
    Zero-Touch Windows Environment Setup & Launcher for NEXUS IMS.
.DESCRIPTION
    Ensures Java 17+, a running MySQL/MariaDB listener on port 3306, and the shaded Fat JAR,
    then launches the Swing desktop application cleanly in the background.
#>

$ErrorActionPreference = "Continue"
Set-Location -Path $PSScriptRoot

function Refresh-SessionPath {
    $machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
    $userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machinePath;$userPath"
}

function Get-JavaMajorVersion {
    $javaCmd = Get-Command java -ErrorAction SilentlyContinue
    if (-not $javaCmd) {
        return 0
    }
    try {
        $output = (& java -version 2>&1 | Out-String)
        if ($output -match 'version\s+"(\d+)(?:\.(\d+))?') {
            $first = [int]$Matches[1]
            if ($first -eq 1 -and $Matches[2]) {
                return [int]$Matches[2]
            }
            return $first
        }
    } catch {
        return 0
    }
    return 0
}

function Test-Port3306Listening {
    return [bool](Get-NetTCPConnection -LocalPort 3306 -State Listen -ErrorAction SilentlyContinue)
}

function Wait-ForPort3306 {
    param([int]$TimeoutSeconds = 10)
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        if (Test-Port3306Listening) {
            return $true
        }
        Start-Sleep -Milliseconds 500
    }
    return $false
}

function Start-DatabaseServices {
    $services = Get-Service -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match 'mysql|mariadb' -or $_.DisplayName -match 'mysql|mariadb'
    }
    foreach ($svc in $services) {
        if ($svc.Status -eq 'Running') {
            continue
        }
        Write-Host "[NEXUS IMS] Starting database service '$($svc.Name)'..." -ForegroundColor Cyan
        try {
            Start-Service -Name $svc.Name -ErrorAction Stop
        } catch {
            Write-Host "[NEXUS IMS] Elevating to start Windows service '$($svc.Name)'..." -ForegroundColor Yellow
            Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"Start-Service -Name '$($svc.Name)'`"" -Verb RunAs -Wait
        }
        if (Wait-ForPort3306 -TimeoutSeconds 8) {
            return $true
        }
    }
    return (Test-Port3306Listening)
}

# 1. Verify Java 17+
Write-Host "[NEXUS IMS] Checking Java 17+ runtime..." -ForegroundColor Cyan
$javaMajor = Get-JavaMajorVersion
if ($javaMajor -lt 17) {
    Write-Host "[NEXUS IMS] Java 17+ not found (detected: $javaMajor). Installing Microsoft.OpenJDK.17 via winget..." -ForegroundColor Yellow
    winget install --id Microsoft.OpenJDK.17 -e --accept-source-agreements --accept-package-agreements
    Refresh-SessionPath

    if ((Get-JavaMajorVersion) -lt 17) {
        $jdkBin = Get-ChildItem -Path "C:\Program Files\Microsoft\jdk-17*\bin" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($jdkBin) {
            $env:Path = "$($jdkBin.FullName);$env:Path"
        }
    }

    $javaMajor = Get-JavaMajorVersion
    if ($javaMajor -lt 17) {
        Write-Error "[NEXUS IMS] Java 17+ installation did not complete cleanly. Please restart your terminal or install JDK 17 manually."
        exit 1
    }
}
Write-Host "[NEXUS IMS] Java $javaMajor ready." -ForegroundColor Green

# 2. Verify TCP port 3306 (MySQL / MariaDB)
if (-not (Test-Port3306Listening)) {
    Write-Host "[NEXUS IMS] Port 3306 is not listening. Checking local MySQL/MariaDB services..." -ForegroundColor Yellow
    $null = Start-DatabaseServices
}

if (-not (Test-Port3306Listening)) {
    Write-Host "[NEXUS IMS] Checking portable XAMPP/Laragon MySQL binaries..." -ForegroundColor Yellow
    $portableCandidates = @(
        "C:\xampp\mysql\bin\mysqld.exe",
        "D:\xampp\mysql\bin\mysqld.exe"
    )
    $laragonBins = @(Get-Item -Path "C:\laragon\bin\mysql\*\bin\mysqld.exe" -ErrorAction SilentlyContinue)
    foreach ($bin in $laragonBins) {
        $portableCandidates += $bin.FullName
    }

    foreach ($exePath in $portableCandidates) {
        if (Test-Path -Path $exePath -PathType Leaf) {
            Write-Host "[NEXUS IMS] Starting portable database server: $exePath" -ForegroundColor Cyan
            Start-Process -FilePath $exePath -WindowStyle Minimized
            if (Wait-ForPort3306 -TimeoutSeconds 10) {
                break
            }
        }
    }
}

if (-not (Test-Port3306Listening)) {
    Write-Host "[NEXUS IMS] No local MySQL/MariaDB instance detected. Installing MariaDB.Server via winget..." -ForegroundColor Yellow
    winget install --id MariaDB.Server -e --accept-source-agreements --accept-package-agreements
    Refresh-SessionPath
    $null = Start-DatabaseServices

    if (-not (Test-Port3306Listening)) {
        Write-Warning "[NEXUS IMS] Port 3306 is still not listening after setup. Ensure MariaDB/MySQL is started on port 3306."
    }
}

if (Test-Port3306Listening) {
    Write-Host "[NEXUS IMS] Database server listening on port 3306." -ForegroundColor Green
}

# 3. Locate or build shaded Fat JAR
$targetDir = Join-Path $PSScriptRoot "target"
$shadedJar = Get-ChildItem -Path $targetDir -Filter "*-shaded.jar" -File -ErrorAction SilentlyContinue | Select-Object -First 1

if (-not $shadedJar) {
    Write-Host "[NEXUS IMS] Shaded JAR not found. Packaging application via .\mvnw.cmd clean package -DskipTests..." -ForegroundColor Cyan
    $mvnwPath = Join-Path $PSScriptRoot "mvnw.cmd"
    & $mvnwPath clean package -DskipTests
    if ($LASTEXITCODE -ne 0) {
        Write-Error "[NEXUS IMS] Maven build failed with exit code $LASTEXITCODE."
        exit $LASTEXITCODE
    }
    $shadedJar = Get-ChildItem -Path $targetDir -Filter "*-shaded.jar" -File -ErrorAction SilentlyContinue | Select-Object -First 1
}

if (-not $shadedJar) {
    Write-Error "[NEXUS IMS] Unable to locate target\*-shaded.jar after build."
    exit 1
}

# 4. Launch NEXUS IMS cleanly with javaw (no persistent console window)
$javawCmd = Get-Command javaw -ErrorAction SilentlyContinue
$javawExe = if ($javawCmd) { $javawCmd.Source } else { "javaw" }

Write-Host "[NEXUS IMS] Launching $($shadedJar.Name)..." -ForegroundColor Green
Start-Process -FilePath $javawExe -ArgumentList "-jar", "`"$($shadedJar.FullName)`"" -WorkingDirectory $PSScriptRoot
