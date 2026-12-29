# Homelab réseau et sécurité

Un petit réseau d'entreprise reconstruit chez moi : VLAN, pare-feu, domaine Active Directory, serveur exposé dans une zone isolée, accès distant par VPN, supervision, et un SIEM qui détecte puis bloque une intrusion simulée. Projet personnel mené en parallèle de ma formation Cisco NetAcad (parcours CCNA). Chaque étape est documentée, **y compris les erreurs**.

**Navigation :** Accueil · [Partie A](docs/partie-a-vlan.md) · [Partie B](docs/partie-b-pfsense-zabbix.md) · [Partie C](docs/partie-c-windows-server.md) · [Partie D](docs/partie-d-securite-exploitation.md) · [Partie E](docs/partie-e-siem-wazuh.md) · [Détection et incidents](docs/detection-et-incidents.md) · [Adressage](docs/plan-adressage.md) · [Règles pfSense](docs/regles-pfsense.md) · [Tests](docs/tests-et-supervision.md) · [Problèmes résolus](docs/problemes-resolus.md) · [Étapes](docs/feuille-de-route.md)

![Architecture du lab : LAN, DMZ et accès distant autour de pfSense](docs/img/schema-homelab-securite.png)

## Par où commencer ?

| Je veux… | Aller à |
|---|---|
| Comprendre le projet en deux minutes | Cette page |
| Voir la sécurité : DMZ, VPN, double authentification, sauvegardes, Ansible | [Partie D](docs/partie-d-securite-exploitation.md) |
| Voir le SIEM : intrusion simulée, alertes et blocage automatique | [Partie E](docs/partie-e-siem-wazuh.md) |
| Voir les alertes et les incidents traités | [Détection et incidents](docs/detection-et-incidents.md) |
| Voir les VLAN, OSPF et l'IPv6 | [Partie A](docs/partie-a-vlan.md) |
| Voir le pare-feu et la supervision | [Partie B](docs/partie-b-pfsense-zabbix.md) |
| Voir Active Directory et les stratégies de groupe | [Partie C](docs/partie-c-windows-server.md) |
| Voir comment j'ai résolu des problèmes | [Problèmes résolus](docs/problemes-resolus.md) |

## L'essentiel : un risque, une protection, une preuve

| Le risque | La protection | La preuve |
|---|---|---|
| Un serveur web piraté ouvre la porte du réseau interne | DMZ isolée par pfSense | [Contrôleur de domaine injoignable depuis la DMZ, tentatives au journal](docs/partie-d-securite-exploitation.md#1-dmz--isoler-le-serveur-exposé) |
| Une console d'administration ouverte sur Internet | VPN avec certificats, limité à un seul service | [Zabbix inaccessible sans VPN, ouvert avec](docs/partie-d-securite-exploitation.md#2-vpn--accéder-au-lab-à-distance) |
| Un mot de passe ou une clé volés | Code à usage unique en plus | [Mauvais code refusé, bon code accepté](docs/partie-d-securite-exploitation.md#3-double-authentification) |
| Des échanges lus sur le réseau | Supervision en SNMPv3 | [Contenu chiffré dans la capture](docs/partie-d-securite-exploitation.md#4-supervision-chiffrée-snmpv3) |
| Un appareil inconnu branché au réseau | Sécurité des ports du switch | [Le port se coupe tout seul](docs/partie-a-vlan.md#bloquer-un-appareil-non-autorisé) |
| Une attaque qui passe inaperçue | Alertes reliées à MITRE ATT&CK | [Scan détecté en 1 min 17 s, compte verrouillé en 42 s](docs/detection-et-incidents.md#matrice-de-détection) |
| Des mots de passe essayés en série depuis l'intérieur | Blocage automatique par le SIEM Wazuh | [Adresse bloquée en moins de deux secondes, libérée 10 minutes après](docs/partie-e-siem-wazuh.md#3-réagir-tout-seul--le-blocage-automatique) |
| Un scan du réseau depuis l'intérieur | Sonde réseau Suricata reliée au SIEM | [Scan détecté, puis relié à la force brute en une alerte de niveau 13](docs/partie-e-siem-wazuh.md#la-sonde-réseau-suricata) |
| Un compte administrateur créé en cachette | Alerte du SIEM | [Ajout au groupe Domain Admins signalé, niveau 12](docs/partie-e-siem-wazuh.md#création-dun-compte-administrateur) |
| Une panne ou une perte de fichiers | Sauvegardes chaque nuit | [Fichier supprimé puis restauré](docs/partie-d-securite-exploitation.md#6-sauvegardes-et-restauration) |
| Un réglage modifié sans que personne ne le voie | Configuration décrite avec Ansible | [Dérive corrigée, second passage sans changement](docs/partie-d-securite-exploitation.md#9-ansible--la-configuration-décrite-comme-du-code) |

## Les machines

| Machine | Système | Rôle |
|---|---|---|
| pfSense | pfSense CE 2.9.2 | Pare-feu, routage entre les zones, serveur VPN, sonde réseau Suricata |
| DC01 | Windows Server 2022 | Active Directory, DNS, DHCP, stratégies de groupe |
| CLIENT01 | Windows 11 | Poste membre du domaine |
| Zabbix | Rocky Linux 8, Zabbix 7.0 | Supervision, journaux et alertes |
| SRV-DMZ01 | Debian 13 | Site web Nginx, dans la DMZ |
| ADMIN01 | Debian 13 | Poste d'administration, Ansible |
| WAZUH01 | Amazon Linux 2023, Wazuh 4.14 | SIEM : journaux réunis, alertes, blocage automatique |
| Machine de test | Kali Linux | Joue l'appareil non autorisé pendant les simulations, éteinte sinon |

Toutes tournent dans VirtualBox. Les VLAN, OSPF, l'IPv6 et la sécurité des ports sont réalisés à part, dans Cisco Packet Tracer.

## Ce qui est réalisé

- **Réseau** : VLAN, routage inter-VLAN, trunk 802.1Q, DHCP, ACL, sécurité des ports, OSPF, IPv6
- **Pare-feu** : règles LAN, DMZ et VPN, ordonnées, testées et journalisées
- **Systèmes** : domaine Active Directory, 3 stratégies de groupe testées, comptes créés par script, serveurs Debian
- **Exploitation** : supervision, sauvegardes restaurées, mises à jour, rapport quotidien, Ansible
- **Sécurité** : DMZ, VPN, double authentification, SNMPv3, durcissement SSH, Sysmon, alertes, fiches d'incident
- **Détection et réaction** : SIEM Wazuh, sonde réseau Suricata, règles écrites pour pfSense, intrusion simulée, corrélation de deux attaques, blocage automatique

Les limites du lab sont écrites en bas des pages concernées.

## Contenu du dépôt

| Dossier | Contenu |
|---|---|
| [`docs/`](docs/) | Les pages du projet et les captures |
| [`configs/`](configs/) | Configurations des switchs, des routeurs et de [Wazuh](configs/wazuh/README.md), sans mot de passe |
| [`scripts/`](scripts/) | Scripts PowerShell ([mode d'emploi](scripts/windows-server/README.md)) , script de sauvegarde Linux et installation des agents Wazuh |
| [`ansible/`](ansible/) | Playbook, inventaire et [mode d'emploi](ansible/README.md) |
| [`rapport/`](rapport/) | [Rapport des parties A à C](rapport/rapport-homelab-final.pdf) (42 pages) et [rapport de la partie E, Wazuh](rapport/rapport-detection-wazuh.pdf) (11 pages) |

## Confidentialité

Ce dépôt est public. Avant publication :

- les mots de passe, clés, codes et jetons de session sont retirés ou masqués ;
- l'adresse Internet du lab n'apparaît nulle part ;
- les adresses en 192.168.x.x et 10.x.x.x sont privées : elles ne mènent à rien depuis l'extérieur ;
- les comptes du domaine et les noms du fichier d'exemple sont fictifs ;
- tous les tests de sécurité ont été faits sur mes propres machines, dans le lab.

## Auteur

**Youcef Fettal** — élève en école d'ingénieur à l'ESIEA.

## Droits

© 2026 Youcef Fettal — tous droits réservés. Le contenu est publié pour consultation, dans le cadre de mon portfolio. Toute copie ou réutilisation, même partielle, demande mon accord écrit.
