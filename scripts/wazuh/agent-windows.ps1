# Installe l'agent Wazuh et le relie a WAZUH01 (a lancer en administrateur)
param([string]$Serveur = '192.168.56.30', [string]$Version = '4.14.12-1')
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$nom     = $env:COMPUTERNAME
$fichier = Join-Path $env:TEMP "wazuh-agent-$Version.msi"
$adresse = "https://packages.wazuh.com/4.x/windows/wazuh-agent-$Version.msi"
$dossier = "${env:ProgramFiles(x86)}\ossec-agent"
$conf    = Join-Path $dossier 'ossec.conf'

try {
  Write-Host "[1/5] Liaison vers $Serveur"
  foreach ($port in 1514, 1515) {
    $client = New-Object Net.Sockets.TcpClient
    try { $client.Connect($Serveur, $port); Write-Host "  port $port : ouvert" }
    catch { throw "Le port $port de $Serveur ne repond pas." }
    finally { $client.Close() }
  }

  Write-Host "[2/5] Telechargement depuis packages.wazuh.com"
  if (-not (Test-Path $fichier)) { Invoke-WebRequest -Uri $adresse -OutFile $fichier -UseBasicParsing }

  Write-Host "[3/5] Verification de la signature"
  $signature = Get-AuthenticodeSignature $fichier
  if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'Wazuh') {
    Remove-Item $fichier
    throw "Signature refusee : $($signature.Status)"
  }
  Write-Host "  signature valide : Wazuh"

  Write-Host "[4/5] Installation"
  $options = "/i `"$fichier`" /qn WAZUH_MANAGER=`"$Serveur`" WAZUH_AGENT_NAME=`"$nom`""
  $p = Start-Process msiexec.exe -ArgumentList $options -Wait -PassThru
  if ($p.ExitCode -notin 0, 3010) { throw "Installation refusee, code $($p.ExitCode)" }

  $texte = [IO.File]::ReadAllText($conf)
  $ajout = ''
  foreach ($journal in 'Microsoft-Windows-Sysmon/Operational', 'Microsoft-Windows-Windows Defender/Operational') {
    $existe = Get-WinEvent -ListLog $journal -ErrorAction SilentlyContinue
    if ($existe -and -not $texte.Contains($journal)) {
      $ajout += "  <localfile>`r`n    <location>$journal</location>`r`n    <log_format>eventchannel</log_format>`r`n  </localfile>`r`n"
      Write-Host "  journal ajoute : $journal"
    }
  }
  if ($ajout) {
    $texte = $texte.TrimEnd() + "`r`n`r`n<ossec_config>`r`n$ajout</ossec_config>`r`n"
    [IO.File]::WriteAllText($conf, $texte, (New-Object Text.UTF8Encoding $false))
  }

  Write-Host "[5/5] Demarrage"
  Restart-Service WazuhSvc
  $etat = Join-Path $dossier 'wazuh-agent.state'
  foreach ($i in 1..24) {
    Start-Sleep 5
    if ((Test-Path $etat) -and (Select-String -Path $etat -Pattern "status='connected'" -Quiet)) { break }
  }
  Write-Host ""
  Get-Service WazuhSvc | Format-Table Name, Status -AutoSize | Out-Host
  if (Test-Path $etat) {
    Select-String -Path $etat -Pattern "^status=" | ForEach-Object { Write-Host "Agent $nom : $($_.Line)" }
  }
  Write-Host "TERMINE" -ForegroundColor Green
}
catch { Write-Host "ARRET : $($_.Exception.Message)" -ForegroundColor Red }
