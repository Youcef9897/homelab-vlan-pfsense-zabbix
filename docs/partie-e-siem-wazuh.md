# Partie E — SIEM Wazuh : détecter et réagir

**Navigation :** [Accueil](../README.md) · [Partie A](partie-a-vlan.md) · [Partie B](partie-b-pfsense-zabbix.md) · [Partie C](partie-c-windows-server.md) · [Partie D](partie-d-securite-exploitation.md) · Partie E · [Détection et incidents](detection-et-incidents.md) · [Adressage](plan-adressage.md) · [Règles pfSense](regles-pfsense.md) · [Tests](tests-et-supervision.md) · [Problèmes résolus](problemes-resolus.md) · [Étapes](feuille-de-route.md)

> **En bref** : un SIEM rassemble les journaux de plusieurs machines et signale ce qui est suspect. Ici, **Wazuh** surveille le contrôleur de domaine, le serveur exposé et le pare-feu, et une sonde réseau **Suricata** observe le trafic. Une machine de test joue un **appareil non autorisé déjà présent dans le réseau** : les quatre comportements simulés ont déclenché une alerte, le **scan** et la **force brute** venus de la même adresse sont **reliés en une seule alerte**, et l'adresse est **bloquée automatiquement, en moins de deux secondes**.

Toutes les simulations ont été faites **sur mes propres machines**, dans le réseau isolé du lab, les 26, 28 et 29 décembre 2026.

| Sujet | Le risque | La protection | La preuve |
|---|---|---|---|
| [Journaux réunis](#1-ce-qui-est-surveillé) | Des traces dispersées que personne ne lit | Tout arrive au même endroit | 2 agents actifs, 7 blocages sur 7 reçus |
| [Scan du réseau](#la-sonde-réseau-suricata) | Un intrus repère les machines | Sonde réseau Suricata | Scan signalé, niveau 10 |
| [Mots de passe SSH](#mots-de-passe-ssh-essayés-en-série) | Un mot de passe deviné | Alerte de force brute | 54 échecs comptés, « Brute Force » reconnu |
| [Compte administrateur](#création-dun-compte-administrateur) | Un accès caché gardé par l'intrus | Alerte de niveau 12 | Ajout au groupe Domain Admins signalé |
| [Antivirus coupé](#désactivation-de-lantivirus) | Une machine sans défense | Alerte dédiée | Protection en temps réel désactivée, signalée |
| [Réaction](#3-réagir-tout-seul--le-blocage-automatique) | L'alerte arrive, mais personne n'est devant l'écran | Blocage automatique, scan et force brute reliés | Adresse bloquée en moins de 2 s, 2 attaques reliées en 1 alerte de niveau 13 |

## 1. Ce qui est surveillé

WAZUH01 (192.168.56.30) est une machine virtuelle officielle de Wazuh, en version 4.14.12, avec 4 Go de mémoire. Le mot de passe d'origine de la console web a été changé : l'ancien est refusé.

| Source | Moyen | Ce qu'elle apporte |
|---|---|---|
| DC01 (Windows Server 2022) | Agent Wazuh | Journal Sécurité, Sysmon, Microsoft Defender |
| SRV-DMZ01 (Debian 13) | Agent Wazuh | Journal système, journaux Nginx, modifications du site web |
| WAZUH01 | Surveillance intégrée | Ses propres connexions SSH |
| pfSense | Journaux envoyés en syslog | Connexions bloquées entre les zones |

![Les deux agents Wazuh, actifs](img/84-wazuh-agents-actifs.png)

Les agents sont installés par script : liaison testée d'abord, puis installation, puis attente de la connexion ([`scripts/wazuh/`](../scripts/wazuh/)). Le script Windows vérifie aussi la signature du programme téléchargé. Pour SRV-DMZ01, **une seule ouverture** a été ajoutée dans pfSense : de ce serveur vers WAZUH01, ports 1514 et 1515 ([règles](regles-pfsense.md#règles-de-la-dmz)).

### Faire lire les journaux de pfSense à Wazuh

Les lignes de pfSense arrivaient sans nom de machine, et Wazuh ne les reconnaissait pas. J'ai écrit une **règle de lecture** (décodeur) et une **règle d'alerte** : [`configs/wazuh/`](../configs/wazuh/).

**Le test :** sept connexions de la DMZ vers DC01, sur les ports 440 à 446. pfSense les bloque toutes :

![Sept connexions de la DMZ vers DC01, toutes refusées](img/85-dmz-sept-tentatives.png)

Le test est lancé une seconde fois une fois les règles en place : **les sept blocages apparaissent dans Wazuh**, avec l'adresse de départ et d'arrivée.

![Wazuh affiche les sept connexions bloquées par pfSense](img/86-wazuh-blocages-pfsense.png)

## 2. Un appareil non autorisé dans le réseau

Le scénario part du cas le plus gênant : l'intrus est **déjà à l'intérieur**, le pare-feu ne l'arrête donc plus. Une machine Kali Linux, branchée sur le LAN, joue ce rôle.

| Comportement simulé | Technique MITRE ATT&CK | Règle Wazuh | Niveau | Résultat |
|---|---|---|---|---|
| Scan du réseau | T1046 | 100202 (Suricata) | 10 | **Détecté par la sonde réseau** |
| Mots de passe SSH essayés en série | T1110 | 5712 | 10 | Détecté, puis bloqué |
| Scan **puis** force brute, même adresse | T1046 + T1110 | 100210 | 13 | Reliés en une alerte, puis bloqué |
| Compte ajouté aux administrateurs du domaine | T1136, T1098 | 60109, 60159 | 8 et 12 | Détecté |
| Antivirus désactivé | T1562.001 | 62152 | 5 | Détecté |

### Scan du réseau

En quelques secondes, `nmap` trouve cinq machines et leurs ports ouverts. Les ports 88, 389 et 445 suffisent à reconnaître un contrôleur de domaine.

![Scan du réseau depuis la machine de test (adresses MAC masquées)](img/87-kali-scan-reseau.png)

Les **agents Wazuh lisent des journaux, pas le trafic**, et entre deux machines du même réseau le trafic ne passe pas par le pare-feu : un scan interne reste donc invisible pour eux. C'était la principale limite du lab. Elle est levée par une **sonde réseau**.

### La sonde réseau Suricata

Suricata est installé **sur pfSense**, sur l'interface LAN, en **mode alerte seulement** : il observe le trafic et signale, sans jamais couper une connexion. Une **règle écrite pour le lab** repère un scan de ports interne — beaucoup de connexions vers des ports différents en quelques secondes — et Suricata envoie ses alertes à Wazuh (décodeur et règles dans [`configs/wazuh/`](../configs/wazuh/)).

Le même scan qu'avant est maintenant **détecté** : Wazuh lève une alerte « scan réseau détecté », de **niveau 10**, avec l'adresse de la machine de test.

![Wazuh : le scan de la machine de test est détecté, niveau 10](img/99-suricata-scan-detecte.jpg)

### Mots de passe SSH essayés en série

La machine de test essaie de se connecter à WAZUH01 avec un compte qui n'existe pas. Wazuh compte **54 échecs d'authentification** sur la période et nomme les techniques : « Password Guessing » et « Brute Force ».

![Tableau de bord Wazuh : 54 échecs d'authentification](img/88-wazuh-force-brute-ssh.jpg)

### Création d'un compte administrateur

Sur DC01, un compte de test est créé, ajouté au groupe **Domain Admins**, puis supprimé aussitôt après la vérification.

![Compte de test créé, ajouté au groupe, puis supprimé (mot de passe masqué)](img/89-dc01-compte-de-test.png)

Wazuh signale la création, puis l'ajout au groupe avec une alerte de **niveau 12** :

![Alertes Wazuh : compte créé et groupe Domain Admins modifié](img/90-wazuh-compte-administrateur.png)

Au passage, la politique de mot de passe du domaine a refusé mon premier mot de passe, jugé trop faible.

### Désactivation de l'antivirus

La protection en temps réel de Microsoft Defender est coupée sur DC01. Wazuh le signale :

![Alerte Wazuh : protection en temps réel désactivée](img/91-wazuh-antivirus-desactive.png)

Elle est ensuite réactivée, et l'état est **vérifié** plutôt que supposé :

![Protection en temps réel de nouveau active](img/92-dc01-antivirus-reactive.png)

## 3. Réagir tout seul : le blocage automatique

**Le risque.** Une alerte ne protège de rien si personne n'est devant l'écran.

**La protection.** Quand Wazuh reconnaît une force brute SSH, il ajoute une règle au pare-feu de la machine visée : l'adresse de l'intrus est bloquée pendant 10 minutes. Une **liste blanche** protège le PC d'administration, pfSense, DC01 et WAZUH01 d'un blocage par erreur. La configuration tient en quelques lignes : [`blocage-automatique.xml`](../configs/wazuh/blocage-automatique.xml).

**La preuve**, d'après les journaux :

| Heure | Événement |
|---|---|
| 13:02:40 | Première tentative |
| 13:03:08 | Huitième ligne d'échec au journal (6 mots de passe refusés) |
| 13:03:09 | Wazuh lève l'alerte 5712 et **bloque l'adresse** |
| 13:13:10 | Le blocage est **retiré automatiquement** |

Côté intrus, la troisième connexion ne reçoit plus aucune réponse :

![La machine de test ne reçoit plus de réponse](img/93-kali-connexion-bloquee.png)

Côté WAZUH01, la règle est bien en place :

![Règle DROP pour l'adresse 192.168.56.101](img/94-wazuh01-regle-de-blocage.png)

Dix minutes plus tard, elle a disparu, et le journal donne l'heure du retrait :

![La règle a disparu, retrait à 13:13:10](img/96-wazuh01-blocage-leve.png)

### Fiche d'incident

| Élément | Constat |
|---|---|
| Date | 28 décembre 2026 |
| Type | Essais répétés de mots de passe en SSH (MITRE T1110) |
| Origine | 192.168.56.101, appareil non autorisé dans le réseau interne |
| Cible | WAZUH01, compte `admin`, qui n'existe pas |
| Détection | Automatique : règle Wazuh 5712, niveau 10 |
| Durée avant blocage | 29 secondes après la première tentative, moins de 2 secondes après le huitième échec |
| Impact | Aucun : toutes les tentatives ont été refusées |
| Action | Adresse bloquée 10 minutes sur WAZUH01, sans intervention |
| Cause | SSH accepte encore les mots de passe et reste ouvert à tout le réseau interne |
| À améliorer | Connexion par clé uniquement, comme sur les autres serveurs Linux, et limitée au poste d'administration |

### Le premier essai avait échoué

La configuration était acceptée, l'alerte se déclenchait, mais **rien n'était bloqué** : j'ai pu continuer à essayer des mots de passe. Le journal donnait la cause : l'outil `iptables`, utilisé par Wazuh pour bloquer, n'était pas installé sur le serveur. Le détail est dans [Problèmes résolus](problemes-resolus.md#28-un-blocage-annoncé-mais-jamais-appliqué-partie-e).

La leçon : **une alerte qui se déclenche ne prouve pas que la protection agit**. Il faut vérifier la règle elle-même.

### Relier deux attaques : scan puis force brute

Un scan seul, ou quelques mots de passe ratés, peuvent être anodins. Les deux **coup sur coup, depuis la même machine**, le sont beaucoup moins. Une règle de corrélation réunit les deux : si une adresse qui a scanné le réseau tente ensuite une force brute SSH dans l'heure, Wazuh lève une alerte unique de **niveau 13**, « Attaque en 2 temps », reliée aux techniques MITRE T1046 et T1110. Cette alerte déclenche elle aussi le blocage.

Le scénario complet a été rejoué le 29 décembre, depuis la machine de test :

| Heure | Événement |
|---|---|
| 13:31:58 | Suricata voit le **scan** de la machine de test |
| 13:33:43 | Wazuh lève l'alerte **« Attaque en 2 temps », niveau 13** |
| 13:33:45 | L'adresse est **bloquée** (firewall-drop) |
| 13:43:45 | Le blocage est **retiré automatiquement**, 10 minutes après |

![Wazuh : scan puis force brute reliés en une alerte de niveau 13](img/100-wazuh-attaque-2-temps.jpg)

![Wazuh : blocage de l'adresse, puis levée automatique 10 minutes après](img/101-wazuh-blocage-et-levee.jpg)

Côté machine de test, pendant le blocage, plus aucune réponse du serveur Wazuh : les quatre paquets du `ping` sont perdus.

![La machine de test ne joint plus le serveur : 100 % de perte](img/102-kali-bloquee-ping.jpg)

## 4. Limites

- Suricata est en **mode alerte seulement** et n'écoute que l'interface LAN : il voit le scan, mais ne le coupe pas lui-même, et ne couvre pas la DMZ.
- Le blocage protège **seulement la machine visée**. Il a été testé sur WAZUH01, pas sur SRV-DMZ01, et l'intrus peut encore joindre les autres machines du LAN.
- La liste blanche ne contient pas encore ADMIN01 ni Zabbix.
- Une alerte de niveau 15 (« Executable file dropped in folder commonly used by malware ») est apparue sur DC01 pendant les tests. Cause probable : l'ouverture de PowerShell, non confirmée.
- La recherche de vulnérabilités de Wazuh est désactivée, pour économiser la mémoire du PC.
- CLIENT01, Zabbix et ADMIN01 n'ont pas d'agent Wazuh.

Le même travail existe en version imprimable : [rapport PDF](../rapport/rapport-detection-wazuh.pdf).
