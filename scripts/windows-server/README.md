# Scripts PowerShell

## Construction du domaine (01 à 05)

Ces fichiers regroupent les commandes exécutées dans le lab pour la [partie C](../../docs/partie-c-windows-server.md), dans l'ordre. Elles ont été lancées **une à une** dans une console PowerShell en administrateur, avec une vérification après chaque étape. Ces fichiers servent de référence : ils n'ont pas été rejoués d'un seul bloc.

| Fichier | Machine | Contenu |
|---|---|---|
| [`01-dc01-adressage.ps1`](01-dc01-adressage.ps1) | DC01 | Adresse fixe, DNS, renommage |
| [`02-dc01-promotion-ad.ps1`](02-dc01-promotion-ad.ps1) | DC01 | Rôle AD DS, forêt `lab.internal`, redirecteur DNS |
| [`03-dc01-dhcp.ps1`](03-dc01-dhcp.ps1) | DC01 | Étendue LAB-LAN, options, réservation de Zabbix |
| [`04-dc01-annuaire-partage-gpo.ps1`](04-dc01-annuaire-partage-gpo.ps1) | DC01 | OU, groupes, utilisateurs, partage RH, politique de mot de passe, GPO |
| [`05-client01-jonction-domaine.ps1`](05-client01-jonction-domaine.ps1) | CLIENT01 | Test du port LDAP et jonction au domaine |

Le script 05 donne son nom définitif au poste pendant la jonction (`-NewName`), et l'adresse MAC du script 03 est à compléter.

## Exploitation (06 à 08)

Ces trois scripts sont utilisés dans la [partie D](../../docs/partie-d-securite-exploitation.md#8-scripts-powershell). Ils peuvent être relancés sans risque de doublon.

| Fichier | Rôle |
|---|---|
| [`06-dc01-import-utilisateurs.ps1`](06-dc01-import-utilisateurs.ps1) | Crée les comptes d'un fichier CSV dans l'unité et le groupe de leur service |
| [`07-dc01-controle-services.ps1`](07-dc01-controle-services.ps1) | Contrôle les services et les disques ; code de sortie 1 en cas d'alerte |
| [`08-dc01-rapport.ps1`](08-dc01-rapport.ps1) | Produit un bulletin HTML et garde les 14 derniers |
| [`utilisateurs-exemple.csv`](utilisateurs-exemple.csv) | Exemple de fichier d'entrée, avec des personnes **fictives** |

Copier les fichiers dans `C:\Scripts` et créer le dossier `C:\Scripts\rapports` avant le premier lancement.

**Aucun mot de passe n'est écrit dans ces fichiers** : ils sont toujours demandés par une invite masquée (`Read-Host -AsSecureString` ou `-Credential`).
