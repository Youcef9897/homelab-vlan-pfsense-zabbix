# Étapes du projet

**Navigation :** [Accueil](../README.md) · [Partie A](partie-a-vlan.md) · [Partie B](partie-b-pfsense-zabbix.md) · [Partie C](partie-c-windows-server.md) · [Partie D](partie-d-securite-exploitation.md) · [Partie E](partie-e-siem-wazuh.md) · [Détection et incidents](detection-et-incidents.md) · [Adressage](plan-adressage.md) · [Règles pfSense](regles-pfsense.md) · [Tests](tests-et-supervision.md) · [Problèmes résolus](problemes-resolus.md) · Étapes

Le projet suit un fil conducteur : **réseaux, puis systèmes, puis supervision, puis sécurité, puis détection**.

## Étape 1 — Le réseau

- [x] VLAN, routage inter-VLAN, DHCP et ACL ([partie A](partie-a-vlan.md))
- [x] Sécurité des ports, OSPF entre deux routeurs et IPv6 ([seconde maquette](partie-a-vlan.md#seconde-maquette--sécurité-des-ports-ospf-et-ipv6))
- [x] Pare-feu pfSense installé, règles écrites et testées ([partie B](partie-b-pfsense-zabbix.md))
- [x] [Plan d'adressage](plan-adressage.md) et configurations exportées sans secret ([`configs/`](../configs/))

## Étape 2 — Les systèmes

- [x] Windows Server 2022 : Active Directory, DNS, DHCP, stratégies de groupe ([partie C](partie-c-windows-server.md))
- [x] Poste client Windows 11 joint au domaine
- [x] Serveur Linux dans une DMZ
- [x] Poste d'administration Linux dédié, avec Ansible

## Étape 3 — L'exploitation

- [x] Supervision de six machines dans Zabbix, avec un [tableau de bord](tests-et-supervision.md#le-tableau-de-bord)
- [x] Sauvegardes planifiées et restaurations testées
- [x] Mises à jour automatiques et contrôlées
- [x] Scripts d'administration et rapport quotidien
- [x] Configuration décrite comme du code

## Étape 4 — La sécurité

- [x] DMZ isolée du réseau interne
- [x] Accès distant par VPN avec certificats
- [x] Double authentification sur la supervision et en SSH
- [x] Supervision chiffrée en SNMPv3
- [x] Alertes reliées au référentiel MITRE ATT&CK, avec temps de détection
- [x] Exercices de panne et d'attaque simulée, une fiche pour chacun

## Étape 5 — Le SIEM

- [x] Serveur Wazuh, agents sur DC01 et SRV-DMZ01
- [x] Journaux de pfSense reçus et compris par Wazuh
- [x] Appareil non autorisé simulé dans le réseau interne : quatre comportements testés
- [x] Sonde réseau Suricata sur pfSense : le scan interne est détecté
- [x] Scan et force brute reliés en une seule alerte (corrélation, niveau 13)
- [x] Blocage automatique d'une force brute SSH, posé puis retiré

Les étapes 3 et 4 sont détaillées dans la [partie D](partie-d-securite-exploitation.md) et dans [Détection et incidents](detection-et-incidents.md), l'étape 5 dans la [partie E](partie-e-siem-wazuh.md).

## Ce que le lab ne couvre pas

- La sonde réseau (Suricata) écoute le LAN en mode alerte seulement : elle ne couvre pas la DMZ et ne bloque pas d'elle-même.
- Pas de redondance : un seul pare-feu et un seul contrôleur de domaine.
- Les VLAN de la partie A sont simulés dans Packet Tracer, sans liaison avec le réseau VirtualBox.
