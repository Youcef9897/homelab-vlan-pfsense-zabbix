# Homelab réseau et sécurité

**J'ai reconstruit chez moi le réseau d'une petite entreprise, je l'ai protégé, puis j'y ai simulé des attaques pour vérifier qu'elles sont détectées.**

Tout tourne sur un seul PC, avec 8 machines virtuelles. C'est un projet personnel, mené en parallèle de ma formation Cisco NetAcad (parcours CCNA). Chaque étape est documentée avec ses preuves, y compris les erreurs.

## Le projet en une minute

- **Les accès** : un pare-feu décide qui peut parler à qui, et un VPN permet d'entrer à distance.
- **Les utilisateurs** : un annuaire Windows gère les comptes, les postes et les droits.
- **Les serveurs** : ils sont surveillés, sauvegardés et remis en conformité avec un outil d'automatisation.
- **Les attaques** : elles déclenchent une alerte, et des mots de passe essayés en série entraînent un blocage automatique.

![Architecture du lab : LAN, DMZ et accès distant autour de pfSense](docs/img/schema-homelab-securite.png)

## Comment tout fonctionne ensemble

1. **pfSense est au centre.** Il sépare Internet, le réseau interne (LAN) et la zone du serveur web exposé (DMZ).
2. **DC01 gère le réseau interne** : les comptes, les noms, les adresses et les règles appliquées aux postes.
3. **Zabbix surveille l'état des machines** et prévient en cas de panne ou de comportement anormal.
4. **Wazuh réunit les journaux** du contrôleur de domaine, du serveur web et du pare-feu. **Suricata**, installé sur pfSense, lui signale ce qui est suspect dans le trafic du LAN.
5. **Quand des mots de passe sont essayés en série, Wazuh réagit** : l'adresse de l'intrus est bloquée pendant 10 minutes sur la machine visée.

**Exemple réel, le 29 décembre :** une machine de test scanne le réseau, puis essaie des mots de passe. Wazuh relie les deux en une seule alerte de niveau 13 et l'adresse est bloquée 2 secondes plus tard. [Voir le déroulé](docs/partie-e-siem-wazuh.md#relier-deux-attaques--scan-puis-force-brute)

## Les étapes du projet

| Étape (cliquer pour les détails) | Ce que j'ai fait |
|---|---|
| [**A. Réseau**](docs/partie-a-vlan.md) | Séparer trois services avec des VLAN, relier deux sites, refuser un appareil inconnu. Simulé à part, dans Cisco Packet Tracer |
| [**B. Pare-feu et supervision**](docs/partie-b-pfsense-zabbix.md) | Installer pfSense, écrire et tester les règles, le surveiller avec Zabbix |
| [**C. Windows**](docs/partie-c-windows-server.md) | Créer le domaine Active Directory, les comptes, les droits et les stratégies de groupe |
| [**D. Sécurité et exploitation**](docs/partie-d-securite-exploitation.md) | Isoler le serveur web, ajouter le VPN, la double authentification, les sauvegardes et Ansible |
| [**E. Détection et réaction**](docs/partie-e-siem-wazuh.md) | Installer Wazuh et Suricata, simuler une intrusion, la détecter et la bloquer |

## Les outils et leur rôle

| Outil | En clair | Dans ce projet |
|---|---|---|
| **VirtualBox** | Fait tourner plusieurs ordinateurs dans un seul | Héberge les 8 machines |
| **Packet Tracer** | Simulateur de matériel Cisco | VLAN, OSPF et IPv6 (étape A) |
| **pfSense** | Pare-feu et routeur | Sépare LAN, DMZ et Internet, fournit le VPN |
| **Active Directory** | Annuaire des comptes et des postes | Domaine sur DC01, avec DNS et DHCP |
| **Zabbix** | Surveille l'état des machines | Disponibilité, services, alertes |
| **Ansible** | Décrit la configuration attendue et la rétablit | Contrôle deux serveurs Linux |
| **Sysmon** | Journal détaillé de Windows | Programmes lancés sur DC01 |
| **Suricata** | Observe le trafic réseau (IDS) | Repère un scan du LAN, sans bloquer lui-même |
| **Wazuh** | Réunit les journaux et donne l'alerte (SIEM) | Alertes, corrélation, blocage automatique |
| **Kali Linux** | Système de test de sécurité | Joue l'intrus pendant les simulations |
| **MITRE ATT&CK** | Catalogue des techniques d'attaque | Donne un nom commun à chaque alerte |

## Les résultats mesurés

| Test | Résultat |
|---|---|
| Mots de passe essayés en série | Adresse bloquée [moins de 2 secondes après le 8ᵉ échec](docs/partie-e-siem-wazuh.md#3-réagir-tout-seul--le-blocage-automatique) |
| Scan puis mots de passe, même machine | [Une seule alerte, niveau 13](docs/partie-e-siem-wazuh.md#relier-deux-attaques--scan-puis-force-brute), puis blocage |
| Compte verrouillé après 5 échecs | [Alerte en 42 secondes](docs/detection-et-incidents.md#matrice-de-détection) |
| Perte du contrôleur de domaine | [Alerte en 3 min 50, retour en 16 minutes environ](docs/detection-et-incidents.md#incidents-simulés) |
| Réglages modifiés sur un serveur | [Corrigés par Ansible, second passage sans changement](docs/partie-d-securite-exploitation.md#9-ansible--la-configuration-décrite-comme-du-code) |

<details>
<summary><b>Toutes les protections testées : un risque, une protection, une preuve</b></summary>

| Le risque | La protection | La preuve |
|---|---|---|
| Un serveur web piraté ouvre la porte du réseau interne | DMZ isolée par pfSense | [Contrôleur de domaine injoignable depuis la DMZ, tentatives au journal](docs/partie-d-securite-exploitation.md#1-dmz--isoler-le-serveur-exposé) |
| Une console d'administration ouverte sur Internet | VPN avec certificats, limité à un seul service | [Zabbix inaccessible sans VPN, ouvert avec](docs/partie-d-securite-exploitation.md#2-vpn--accéder-au-lab-à-distance) |
| Un mot de passe ou une clé volés | Code à usage unique en plus | [Mauvais code refusé, bon code accepté](docs/partie-d-securite-exploitation.md#3-double-authentification) |
| Des échanges lus sur le réseau | Supervision en SNMPv3 | [Contenu chiffré dans la capture](docs/partie-d-securite-exploitation.md#4-supervision-chiffrée-snmpv3) |
| Un appareil inconnu branché au réseau | Sécurité des ports du switch | [Le port se coupe tout seul](docs/partie-a-vlan.md#bloquer-un-appareil-non-autorisé) |
| Une attaque qui passe inaperçue | Alertes reliées à MITRE ATT&CK | [Scan venu de la DMZ signalé en 1 min 17 s, compte verrouillé signalé en 42 s](docs/detection-et-incidents.md#matrice-de-détection) |
| Des mots de passe essayés en série depuis l'intérieur | Blocage automatique par le SIEM Wazuh | [Adresse bloquée moins de 2 s après le 8ᵉ échec, libérée 10 minutes plus tard](docs/partie-e-siem-wazuh.md#3-réagir-tout-seul--le-blocage-automatique) |
| Un scan du réseau depuis l'intérieur | Sonde réseau Suricata reliée au SIEM | [Scan détecté, puis relié à la force brute en une alerte de niveau 13](docs/partie-e-siem-wazuh.md#la-sonde-réseau-suricata) |
| Un compte administrateur créé en cachette | Alerte du SIEM | [Ajout au groupe Domain Admins signalé, niveau 12](docs/partie-e-siem-wazuh.md#création-dun-compte-administrateur) |
| Une panne ou une perte de fichiers | Sauvegardes chaque nuit | [Fichier supprimé puis restauré](docs/partie-d-securite-exploitation.md#6-sauvegardes-et-restauration) |
| Un réglage modifié sans que personne ne le voie | Configuration décrite avec Ansible | [Dérive corrigée, second passage sans changement](docs/partie-d-securite-exploitation.md#9-ansible--la-configuration-décrite-comme-du-code) |

</details>

<details>
<summary><b>Les 8 machines en détail</b></summary>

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

</details>

**Ce que le lab ne fait pas :** Suricata ne couvre pas la DMZ, le blocage automatique a été testé sur une seule machine, et rien n'est en double (un seul pare-feu, un seul contrôleur de domaine). Les limites sont écrites en bas des pages concernées.

## Pour aller plus loin

- [Détection et incidents](docs/detection-et-incidents.md) : les alertes, les fausses alertes triées, les incidents traités
- [Problèmes résolus](docs/problemes-resolus.md) : 31 problèmes rencontrés, avec le diagnostic
- [Tests et supervision](docs/tests-et-supervision.md) : chaque test et son résultat, le [tableau de bord Zabbix](docs/tests-et-supervision.md#le-tableau-de-bord)
- [Règles pfSense](docs/regles-pfsense.md) · [Adressage](docs/plan-adressage.md) · [Étapes](docs/feuille-de-route.md)
- Rapports PDF : [parties A à C](rapport/rapport-homelab-final.pdf) (42 pages) et [partie E, Wazuh](rapport/rapport-detection-wazuh.pdf) (15 pages)

| Dossier | Contenu |
|---|---|
| [`configs/`](configs/) | Configurations des switchs, des routeurs et de [Wazuh](configs/wazuh/README.md), sans mot de passe |
| [`scripts/`](scripts/) | Scripts [PowerShell](scripts/windows-server/README.md), sauvegarde Linux et installation des agents Wazuh |
| [`ansible/`](ansible/) | Playbook, inventaire et [mode d'emploi](ansible/README.md) |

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
