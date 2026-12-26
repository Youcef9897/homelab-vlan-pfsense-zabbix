# 08-dc01-rapport.ps1 (DC01, PowerShell en administrateur)
# Bulletin HTML de DC01 : verdict, points a traiter ou a surveiller, voyants des
# services et jauges des disques (script 07), sauvegarde, comptes AD par OU.
# Page autonome : aucun fichier ni site externe. Garde les 14 derniers bulletins.
# Fichier en ASCII pur : les accents de la page sont ecrits en entites HTML.
param(
    [string]$Dossier = "C:\Scripts\rapports",
    [int]$Garder = 14,
    [string]$Auteur = "Youcef Fettal"
)

Import-Module ActiveDirectory
$base       = "DC=lab,DC=internal"
$maintenant = Get-Date
$culture    = [Globalization.CultureInfo]::GetCultureInfo("fr-FR")

# Nombre a la francaise (virgule), accord singulier / pluriel, cellule de tableau
function Fr($n) { ([string]$n).Replace(".", ",") }
function Pl([int]$n, [string]$un, [string]$plusieurs) { if ($n -gt 1) { "$n $plusieurs" } else { "$n $un" } }
function Cellule([int]$n) { if ($n -eq 0) { '<td class="zero">0</td>' } else { "<td>$n</td>" } }

# Modeles HTML. Entre apostrophes, rien n'est interprete : {0}, {1}... sont remplis avec -f.
$mVoyant = '<li class="{0}"><i></i><span class="nom">{1}</span><span class="id">{2}</span><span class="etat">{3}</span></li>'
$mDisque = '<div class="disque {0}"><div class="tete"><span class="lettre">{1}</span><span class="etat"><i></i>{2}</span></div><div class="jauge" title="{3}"><div class="plein" style="width:{4}%"></div></div><p class="note">{3}</p></div>'
$mPion   = '<i class="{0}" title="{1} : {2}"></i>'
$mLigne  = '<tr><th scope="row">{0}</th><td class="pions">{1}</td>{2}{3}{4}{5}</tr>'
$mListe  = '<div class="liste {0}"><h2>{1}</h2><ul><li>{2}</li></ul></div>'

# ---------- 1. Collecte ----------

# Services et disques : on reutilise le script 07
$controle = & "$PSScriptRoot\07-dc01-controle-services.ps1" -PassThru
$services = @($controle | Where-Object { $_.Type -eq "Service" })
$disques  = @($controle | Where-Object { $_.Type -eq "Disque" })
$svcKO    = @($services | Where-Object { $_.Statut -eq "ALERTE" })
$dskKO    = @($disques  | Where-Object { $_.Statut -eq "ALERTE" })

# Comptes par OU (les OU creees par le script 04), avec un pion par compte
$comptes = foreach ($ou in "ADMIN", "RH", "INVITES") {
    $u = @(Get-ADUser -Filter * -SearchBase "OU=$ou,$base" -Properties LastLogonDate, pwdLastSet | Sort-Object SamAccountName)
    $pions = foreach ($c in ($u | Select-Object -First 60)) {
        if (-not $c.Enabled) { $genre = "off"; $sens = "d&eacute;sactiv&eacute;" } elseif (-not $c.LastLogonDate) { $genre = "neuf"; $sens = "jamais connect&eacute;" } else { $genre = "actif"; $sens = "d&eacute;j&agrave; connect&eacute;" }
        $mPion -f $genre, $c.SamAccountName, $sens
    }
    [pscustomobject]@{
        OU          = $ou
        Pions       = ($pions -join "")
        Comptes     = $u.Count
        Desactives  = @($u | Where-Object { -not $_.Enabled }).Count
        JamaisCo    = @($u | Where-Object { -not $_.LastLogonDate }).Count
        MdpAChanger = @($u | Where-Object { $_.pwdLastSet -eq 0 }).Count
    }
}
$totalComptes = [int]($comptes | Measure-Object -Property Comptes -Sum).Sum
$totalDesac   = [int]($comptes | Measure-Object -Property Desactives -Sum).Sum
$totalJamais  = [int]($comptes | Measure-Object -Property JamaisCo -Sum).Sum
$totalMdp     = [int]($comptes | Measure-Object -Property MdpAChanger -Sum).Sum
$verrouilles  = @(Search-ADAccount -LockedOut -UsersOnly)

# Derniere sauvegarde reussie (journal Microsoft-Windows-Backup, evenement 4)
$sauv = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Backup'; Id = 4 } -MaxEvents 1 -ErrorAction SilentlyContinue
if ($sauv) {
    $ageSauv   = [math]::Round(($maintenant - $sauv.TimeCreated).TotalHours, 1)
    $dateSauv  = $sauv.TimeCreated.ToString("d MMMM", $culture) + " &agrave; " + $sauv.TimeCreated.ToString("HH:mm")
    $fraicheur = [string][math]::Min(100, [math]::Round($ageSauv / 26 * 100))
    if ($ageSauv -le 26) { $statutSauv = "OK" } else { $statutSauv = "ALERTE" }
} else {
    $ageSauv = $null; $dateSauv = "jamais"; $fraicheur = "100"; $statutSauv = "ALERTE"
}

# Identite de la machine
$os      = Get-CimInstance Win32_OperatingSystem
$systeme = ($os.Caption -replace '^Microsoft ', '').Trim()
$duree   = $maintenant - $os.LastBootUpTime
if ($duree.Days -gt 0) {
    $jours  = Pl $duree.Days "jour" "jours"
    $allume = "$jours et $($duree.Hours) h"
} else {
    $allume = "$($duree.Hours) h $($duree.Minutes.ToString('00')) min"
}
$ip = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -like "192.168.*" } | Select-Object -First 1).IPAddress
if (-not $ip) { $ip = "adresse inconnue" }

# ---------- 2. Ce qu'il faut traiter, ce qu'il faut surveiller ----------

$etatsFr = @{ "Running" = "D&eacute;marr&eacute;"; "Stopped" = "Arr&ecirc;t&eacute;"; "Absent" = "Introuvable" }

$aTraiter = @()
foreach ($s in $svcKO) {
    $etat = $etatsFr[$s.Valeur]
    if (-not $etat) { $etat = $s.Valeur }
    $aTraiter += "Le service $($s.Element) ne tourne pas (&eacute;tat : $($etat.ToLower()))."
}
foreach ($d in $dskKO) {
    $place = Fr $d.Valeur
    $aTraiter += "Le disque $($d.Element) manque de place : $place."
}
if ($statutSauv -eq "ALERTE") { $aTraiter += "La derni&egrave;re sauvegarde r&eacute;ussie est absente ou a plus de 26 heures (derni&egrave;re : $dateSauv)." }
if ($verrouilles.Count -gt 0) {
    $combien  = Pl $verrouilles.Count "compte est verrouill&eacute;" "comptes sont verrouill&eacute;s"
    $lesquels = ($verrouilles | ForEach-Object { $_.SamAccountName }) -join ", "
    $aTraiter += "$combien : $lesquels."
}

$aSurveiller = @()
if ($totalMdp -gt 0) {
    $combien = Pl $totalMdp "compte doit" "comptes doivent"
    $aSurveiller += "$combien changer de mot de passe &agrave; la prochaine ouverture de session."
}
if ($totalJamais -gt 0) {
    $combien = Pl $totalJamais "compte n'a" "comptes n'ont"
    $aSurveiller += "$combien encore jamais ouvert de session."
}

$alertes = $aTraiter.Count

if ($alertes -gt 0) {
    $classeVerdict = "ko"; $signe = "!"
    $verdict       = (Pl $alertes "probl&egrave;me" "probl&egrave;mes") + " &agrave; traiter."
    $suite         = "Le d&eacute;tail est juste en dessous."
} elseif ($aSurveiller.Count -gt 0) {
    $classeVerdict = "ok"; $signe = "&#10003;"
    $verdict       = "Tout fonctionne."
    $suite         = "Rien de bloquant. " + (Pl $aSurveiller.Count "point reste" "points restent") + " &agrave; garder &agrave; l'&oelig;il."
} else {
    $classeVerdict = "ok"; $signe = "&#10003;"
    $verdict       = "Tout fonctionne."
    $suite         = "Rien &agrave; signaler."
}

# ---------- 3. Morceaux de page ----------

$listes = ""
if ($aTraiter.Count -gt 0)    { $listes += $mListe -f "ko", "&Agrave; traiter", ($aTraiter -join "</li><li>") }
if ($aSurveiller.Count -gt 0) { $listes += $mListe -f "att", "&Agrave; surveiller", ($aSurveiller -join "</li><li>") }

# Voyants des services : nom lisible, identifiant Windows, etat en francais
$voyants = ""
foreach ($s in $services) {
    $nom = $s.Element; $id = ""
    if ($s.Element -match '^(.+) \((.+)\)$') { $nom = $Matches[1]; $id = $Matches[2] }
    $etat = $etatsFr[$s.Valeur]
    if (-not $etat) { $etat = $s.Valeur }
    if ($s.Statut -eq "OK") { $classe = "ok" } else { $classe = "ko" }
    $voyants += $mVoyant -f $classe, $nom, $id, $etat
}
$svcOK     = $services.Count - $svcKO.Count
$resumeSvc = "$svcOK sur $($services.Count) d&eacute;marr&eacute;s"

# Jauges des disques : la barre montre l'espace utilise
$jauges = ""
foreach ($d in $disques) {
    if ($d.Statut -eq "OK") { $classe = "ok" } else { $classe = "ko" }
    $utilise = "0"; $resume = Fr $d.Valeur; $detail = Fr $d.Valeur
    if ($d.Valeur -match '^([0-9.]+) % libre \(([0-9.]+) Go sur ([0-9.]+) Go\)$') {
        $libre = $Matches[1]; $goLibre = $Matches[2]; $goTotal = $Matches[3]
        $utilise = [string][math]::Round(100 - [double]$libre, 1)
        $resume  = (Fr $libre) + " % libre"
        $detail  = (Fr $goLibre) + " Go libres sur " + (Fr $goTotal) + " Go"
    }
    $jauges += $mDisque -f $classe, $d.Element, $resume, $detail, $utilise
}
$dskOK     = $disques.Count - $dskKO.Count
$resumeDsk = "$dskOK sur $($disques.Count) avec assez de place"

# Sauvegarde
if ($sauv) {
    $faitSauv = "il y a " + (Fr $ageSauv) + " h"
    $notaSauv = "Derni&egrave;re r&eacute;ussite le $dateSauv."
} else {
    $faitSauv = "aucune"
    $notaSauv = "Aucune sauvegarde r&eacute;ussie dans le journal de Windows."
}
if ($statutSauv -eq "OK") { $classeSauv = "ok"; $etatSauv = "&Agrave; jour" } else { $classeSauv = "ko"; $etatSauv = "En retard" }

# Comptes : un pion par compte, les zeros du tableau sont estompes
$lignesCpt = ""
foreach ($ligne in $comptes) {
    $lignesCpt += $mLigne -f $ligne.OU, $ligne.Pions, (Cellule $ligne.Comptes), (Cellule $ligne.Desactives), (Cellule $ligne.JamaisCo), (Cellule $ligne.MdpAChanger)
}
$ligneTotal = ($mLigne -f "Total", "", (Cellule $totalComptes), (Cellule $totalDesac), (Cellule $totalJamais), (Cellule $totalMdp)).Replace('<tr>', '<tr class="total">')
if ($verrouilles.Count -eq 0) { $notaCpt = "aucun verrouill&eacute;" } else { $notaCpt = "dont " + (Pl $verrouilles.Count "verrouill&eacute;" "verrouill&eacute;s") }
$resumeCpt = (Pl $totalComptes "compte" "comptes") + ", " + $notaCpt

$jour  = $maintenant.ToString("dddd d MMMM yyyy", $culture)
$heure = $maintenant.ToString("HH:mm")

# ---------- 4. La page ----------

$html = @"
<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>DC01, bulletin du $jour</title>
<style>
  :root {
    --nuit: #0a0f18; --panneau: #111927; --creux: #0c121d; --trait: #212c3d;
    --texte: #e9edf5; --discret: #93a0b8;
    --bleu: #5b9dff; --vert: #34d17f; --ambre: #f5a524; --rouge: #ff5d5d;
    --lueur: 52, 209, 127;
  }
  body.etat-ko { --lueur: 255, 93, 93; }
  * { box-sizing: border-box; }
  body { margin: 0; padding: 0 20px 40px; color: var(--texte); font: 15px/1.5 "Segoe UI", Arial, sans-serif;
         background: radial-gradient(900px 480px at 14% -6%, rgba(var(--lueur), .20), transparent 68%) no-repeat, var(--nuit); }
  h1, h2, .grand, .lettre, .machine b, .releve b { font-family: Bahnschrift, "Segoe UI", Arial, sans-serif; }
  p, h1, h2 { margin: 0; }
  .page { max-width: 980px; margin: 0 auto; }

  .haut { display: flex; justify-content: space-between; align-items: center; padding: 22px 0 0; color: var(--discret); font-size: 14px; }
  .machine b { color: var(--texte); font-size: 18px; font-weight: 600; margin-right: 8px; }
  .releve { border: 1px solid var(--trait); border-radius: 999px; padding: 5px 14px; background: rgba(255, 255, 255, .03); }
  .releve b { color: var(--texte); font-weight: 600; font-variant-numeric: tabular-nums; }

  .verdict { display: flex; gap: 22px; align-items: flex-start; padding: 44px 0 40px; }
  .signe { flex: none; width: 58px; height: 58px; margin-top: 30px; border-radius: 50%; background: rgb(var(--lueur));
           color: #06110b; font-size: 32px; font-weight: 700; display: flex; align-items: center; justify-content: center;
           box-shadow: 0 0 0 8px rgba(var(--lueur), .14), 0 0 44px rgba(var(--lueur), .55); animation: souffle 3.6s ease-in-out infinite; }
  body.etat-ko .signe { border-radius: 14px; color: #1a0505; }
  @keyframes souffle { 50% { box-shadow: 0 0 0 11px rgba(var(--lueur), .10), 0 0 64px rgba(var(--lueur), .80); } }
  .verdict .date { color: var(--discret); }
  .verdict h1 { font-size: 64px; font-weight: 600; line-height: 1.08; letter-spacing: -.5px; margin: 2px 0 8px; }
  .verdict .suite { font-size: 18px; }
  .verdict .identite { color: var(--discret); font-size: 14px; margin-top: 10px; }

  .titre { display: flex; justify-content: space-between; align-items: baseline; gap: 16px; margin-bottom: 14px; }
  .titre h2 { font-size: 19px; font-weight: 600; }
  .titre p { color: var(--discret); font-size: 14px; white-space: nowrap; }
  .note { color: var(--discret); font-size: 13px; }

  .etat { display: inline-flex; align-items: center; gap: 8px; white-space: nowrap; }
  .etat i, .voyants i { flex: none; width: 11px; height: 11px; border-radius: 50%; background: var(--vert);
                        box-shadow: 0 0 0 3px rgba(52, 209, 127, .16), 0 0 12px rgba(52, 209, 127, .8); }
  .ko .etat i, .voyants .ko i { width: 18px; height: 18px; border-radius: 5px; background: var(--rouge); color: #1a0505;
                                font: 700 13px/18px "Segoe UI", Arial, sans-serif; text-align: center;
                                box-shadow: 0 0 0 3px rgba(255, 93, 93, .16), 0 0 14px rgba(255, 93, 93, .8); }
  .ko .etat i:before, .voyants .ko i:before { content: "!"; }

  .facade { margin-bottom: 18px; }
  .voyants { list-style: none; margin: 0; padding: 0; display: grid; grid-template-columns: repeat(6, 1fr); gap: 1px;
             background: var(--trait); border: 1px solid var(--trait); border-radius: 14px; overflow: hidden; }
  .voyants li { background: var(--creux); padding: 18px 16px 16px; display: flex; flex-direction: column; }
  .voyants i { margin-bottom: 14px; }
  .voyants .ko i { margin-bottom: 7px; }
  .voyants .nom { font-weight: 600; line-height: 1.3; }
  .voyants .id { color: var(--discret); font-size: 12px; }
  .voyants .etat { color: var(--discret); font-size: 13px; margin-top: 10px; }
  .voyants .ko { background: #1c1216; }
  .voyants .ko .etat { color: var(--texte); font-weight: 600; }

  .liste { margin-bottom: 18px; padding: 14px 20px 16px; border-radius: 14px; border: 1px solid rgba(245, 165, 36, .35);
           border-left: 6px solid var(--ambre); background: rgba(245, 165, 36, .08); }
  .liste.ko { border-color: rgba(255, 93, 93, .4); border-left-color: var(--rouge); background: rgba(255, 93, 93, .09); }
  .liste h2 { font-size: 17px; font-weight: 600; margin-bottom: 4px; }
  .liste ul { margin: 0; padding-left: 18px; }

  .duo { display: grid; grid-template-columns: 1fr 1fr; gap: 18px; }
  .carte { background: var(--panneau); border: 1px solid var(--trait); border-radius: 14px; padding: 20px 22px 22px; margin-bottom: 18px;
           display: flex; flex-direction: column; }
  .carte .bas { margin-top: auto; padding-top: 14px; }

  .disque { padding: 4px 0 12px; }
  .disque + .disque { border-top: 1px solid var(--trait); padding-top: 12px; }
  .disque .tete { display: flex; justify-content: space-between; align-items: baseline; }
  .lettre { font-size: 22px; font-weight: 600; }
  .jauge { height: 10px; border-radius: 5px; background: rgba(91, 157, 255, .18); margin: 8px 0 6px; overflow: hidden; }
  .jauge .plein { height: 100%; min-width: 8px; border-radius: 5px; background: var(--bleu); }
  .ko .jauge { background: rgba(255, 93, 93, .2); }
  .ko .jauge .plein { background: var(--rouge); }

  .grand { font-size: 44px; font-weight: 600; line-height: 1.1; margin-top: 2px; }

  table { width: 100%; border-collapse: collapse; table-layout: fixed; font-variant-numeric: tabular-nums; }
  thead th { font-size: 13px; font-weight: 400; color: var(--discret); text-align: right; padding: 0 0 8px 12px;
             vertical-align: bottom; border-bottom: 1px solid var(--trait); }
  tbody th, tbody td { padding: 10px 0 10px 12px; border-bottom: 1px solid var(--trait); }
  tbody td { text-align: right; }
  tbody th { text-align: left; font-weight: 600; }
  thead th:first-child { width: 15%; }
  thead th:nth-child(2) { width: 27%; }
  thead th:first-child, thead th:nth-child(2), tbody td.pions { text-align: left; }
  thead th:first-child, tbody th { padding-left: 0; }
  td.zero { color: #56627a; }
  tr.total th, tr.total td { border-top: 2px solid #3a4860; border-bottom: 0; font-weight: 600; }
  .pions i, .legende i { display: inline-block; width: 12px; height: 12px; border-radius: 50%; margin-right: 5px; vertical-align: -1px; }
  i.actif { background: var(--bleu); }
  i.neuf { border: 2px solid #6f80a0; }
  i.off { background: #364256; }
  .legende { margin-top: 14px; color: var(--discret); font-size: 13px; }
  .legende i { margin-left: 16px; }
  .legende i:first-child { margin-left: 0; }

  .pied { color: var(--discret); font-size: 13px; padding-top: 4px; }

  @media (max-width: 820px) {
    .voyants { grid-template-columns: repeat(3, 1fr); }
    .duo { grid-template-columns: 1fr; gap: 0; }
    .verdict h1 { font-size: 44px; }
    .signe { margin-top: 26px; width: 46px; height: 46px; font-size: 26px; }
    thead th:nth-child(2), td.pions { display: none; }
  }
  @media (prefers-reduced-motion: reduce) { .signe { animation: none; } }
  @media print {
    :root { --nuit: #fff; --panneau: #fff; --creux: #fff; --trait: #c9d1dc; --texte: #111a26; --discret: #4c596b; }
    body { background: #fff; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
    .signe, .etat i, .voyants i { box-shadow: none; animation: none; }
  }
</style>
</head>
<body class="etat-$classeVerdict">
<div class="page">
  <header class="haut">
    <p class="machine"><b>DC01</b>contr&ocirc;leur de domaine de lab.internal</p>
    <p class="releve">Relev&eacute; de <b>$heure</b></p>
  </header>

  <section class="verdict">
    <div class="signe" aria-hidden="true">$signe</div>
    <div>
      <p class="date">Bulletin du $jour</p>
      <h1>$verdict</h1>
      <p class="suite">$suite</p>
      <p class="identite">Adresse $ip, sous $systeme, allum&eacute; depuis $allume.</p>
    </div>
  </section>

  <section class="facade">
    <div class="titre"><h2>Services dont d&eacute;pend le domaine</h2><p>$resumeSvc</p></div>
    <ul class="voyants">$voyants</ul>
  </section>

  $listes

  <div class="duo">
    <section class="carte">
      <div class="titre"><h2>Disques</h2><p>$resumeDsk</p></div>
      $jauges
    </section>
    <section class="carte $classeSauv">
      <div class="titre"><h2>Sauvegarde de l'&eacute;tat syst&egrave;me</h2><p class="etat"><i></i>$etatSauv</p></div>
      <p class="grand">$faitSauv</p>
      <p class="note">$notaSauv</p>
      <div class="jauge" title="Part des 26 heures tol&eacute;r&eacute;es d&eacute;j&agrave; &eacute;coul&eacute;e"><div class="plein" style="width:$fraicheur%"></div></div>
      <p class="note bas">Planifi&eacute;e chaque nuit &agrave; 03:00 sur le disque S:. En retard au-del&agrave; de 26 heures.</p>
    </section>
  </div>

  <section class="carte">
    <div class="titre"><h2>Comptes par unit&eacute; d'organisation</h2><p>$resumeCpt</p></div>
    <table>
      <thead><tr><th scope="col">Unit&eacute;</th><th scope="col">Un point par compte</th><th scope="col">Comptes</th><th scope="col">D&eacute;sactiv&eacute;s</th><th scope="col">Jamais connect&eacute;s</th><th scope="col">Mot de passe &agrave; changer</th></tr></thead>
      <tbody>$lignesCpt$ligneTotal</tbody>
    </table>
    <p class="legende"><i class="actif"></i>d&eacute;j&agrave; connect&eacute;<i class="neuf"></i>jamais connect&eacute;<i class="off"></i>d&eacute;sactiv&eacute;</p>
  </section>

  <p class="pied">Bulletin produit par le script 08-dc01-rapport.ps1 du homelab de $Auteur. Les $Garder derniers sont gard&eacute;s dans $Dossier.</p>
</div>
</body>
</html>
"@

# ---------- 5. Enregistrement et rotation ----------

$fichier = Join-Path $Dossier ("rapport-DC01-" + $maintenant.ToString("yyyy-MM-dd_HHmm") + ".html")
$html | Out-File -FilePath $fichier -Encoding UTF8

Get-ChildItem $Dossier -Filter "rapport-DC01-*.html" | Sort-Object LastWriteTime -Descending |
    Select-Object -Skip $Garder | Remove-Item

Write-Host "Rapport cree : $fichier ($alertes alerte(s))"
exit 0
