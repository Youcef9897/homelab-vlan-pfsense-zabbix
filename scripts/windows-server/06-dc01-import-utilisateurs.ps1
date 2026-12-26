# 06-dc01-import-utilisateurs.ps1 (DC01, PowerShell en administrateur)
# Cree les comptes du CSV dans l'OU de leur service (ADMIN, RH, INVITES)
# et les ajoute au groupe GG_<service>, comme rh01, adm01 et inv01 (script 04).
# Relancable : un compte qui existe deja est ignore.
# Aucun mot de passe dans ce fichier : il est demande dans une invite masquee.
param(
    [string]$Csv = "C:\Scripts\utilisateurs-exemple.csv"
)

Import-Module ActiveDirectory
$base     = "DC=lab,DC=internal"
$services = "ADMIN", "RH", "INVITES"

$pw = Read-Host -AsSecureString "Mot de passe initial des nouveaux comptes (10 caracteres, complexe)"

$crees = 0; $ignores = 0; $erreurs = 0

foreach ($u in Import-Csv -Path $Csv -Delimiter ';') {
    $login   = $u.Login.Trim().ToLower()
    $service = $u.Service.Trim().ToUpper()

    if ($services -notcontains $service) {
        Write-Warning "$login : service inconnu '$service', ligne ignoree"
        $erreurs++; continue
    }

    if (Get-ADUser -Filter "SamAccountName -eq '$login'") {
        Write-Host "$login existe deja : ignore"
        $ignores++; continue
    }

    try {
        New-ADUser -Name $login -SamAccountName $login -UserPrincipalName "$login@lab.internal" `
            -GivenName $u.Prenom -Surname $u.Nom -DisplayName "$($u.Prenom) $($u.Nom)" `
            -Department $service -Path "OU=$service,$base" `
            -AccountPassword $pw -ChangePasswordAtLogon $true -Enabled $true -ErrorAction Stop
        Add-ADGroupMember -Identity "GG_$service" -Members $login -ErrorAction Stop
        Write-Host "$login cree dans OU=$service et ajoute a GG_$service"
        $crees++
    }
    catch {
        Write-Warning "$login : $($_.Exception.Message)"
        $erreurs++
    }
}

Write-Host ""
Write-Host "Bilan : $crees cree(s), $ignores ignore(s), $erreurs erreur(s)"
