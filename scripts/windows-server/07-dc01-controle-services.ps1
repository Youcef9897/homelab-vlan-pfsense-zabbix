# 07-dc01-controle-services.ps1 (DC01, PowerShell en administrateur)
# Verifie les services essentiels de DC01 et l'espace libre des disques.
# Affiche un tableau OK / ALERTE. Code de sortie 1 s'il y a au moins une alerte.
# Les resultats sont des objets : le script 08 (rapport) les reutilise.
param(
    [int]$SeuilDisque = 20,  # alerte si un disque a moins de 20 % d'espace libre
    [switch]$PassThru        # renvoie les objets au lieu d'afficher le tableau (script 08)
)

$services = [ordered]@{
    "NTDS"           = "Active Directory"
    "DNS"            = "Serveur DNS"
    "DHCPServer"     = "Serveur DHCP"
    "Netlogon"       = "Netlogon"
    "W32Time"        = "Heure Windows"
    "Zabbix Agent 2" = "Agent Zabbix"
}

$resultats = @()

foreach ($nom in $services.Keys) {
    $s = Get-Service -Name $nom -ErrorAction SilentlyContinue
    if ($s) { $etat = [string]$s.Status } else { $etat = "Absent" }
    if ($etat -eq "Running") { $statut = "OK" } else { $statut = "ALERTE" }
    $resultats += [pscustomobject]@{
        Type    = "Service"
        Element = "$($services[$nom]) ($nom)"
        Valeur  = $etat
        Statut  = $statut
    }
}

foreach ($d in Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3") {
    $libre = [math]::Round($d.FreeSpace / $d.Size * 100, 1)
    if ($libre -ge $SeuilDisque) { $statut = "OK" } else { $statut = "ALERTE" }
    $resultats += [pscustomobject]@{
        Type    = "Disque"
        Element = $d.DeviceID
        Valeur  = "$libre % libre ($([math]::Round($d.FreeSpace / 1GB, 1)) Go sur $([math]::Round($d.Size / 1GB, 1)) Go)"
        Statut  = $statut
    }
}

if ($PassThru) { $resultats } else { $resultats | Format-Table -AutoSize | Out-Host }

$alertes = @($resultats | Where-Object Statut -eq "ALERTE").Count
Write-Host ""
Write-Host "Controle du $(Get-Date -Format 'dd/MM/yyyy HH:mm') : $alertes alerte(s)"
if ($alertes -gt 0) { exit 1 } else { exit 0 }
