# Tests de connectivité et supervision

**Navigation :** [Accueil](../README.md) · [Partie A](partie-a-vlan.md) · [Partie B](partie-b-pfsense-zabbix.md) · [Partie C](partie-c-windows-server.md) · [Partie D](partie-d-securite-exploitation.md) · [Partie E](partie-e-siem-wazuh.md) · [Détection et incidents](detection-et-incidents.md) · [Adressage](plan-adressage.md) · [Règles pfSense](regles-pfsense.md) · Tests · [Problèmes résolus](problemes-resolus.md) · [Étapes](feuille-de-route.md)

## Tests réalisés

### Partie A — VLAN (Packet Tracer)

| Test | Commande ou action | Résultat attendu | Résultat obtenu | Statut |
|---|---|---|---|---|
| Affectation des ports aux VLAN | `show vlan brief` | Chaque port dans son VLAN | Conforme (capture de la page Partie A) | Réalisé |
| Transport des VLAN sur le trunk | `show interfaces trunk` | Les trois VLAN transportés vers le routeur | Conforme (capture de la page Partie A) | Réalisé |
| Routage inter-VLAN | `ping` entre deux PC de VLAN différents | Réponse reçue | Ping réussi (capture de la page Partie A) | Réalisé |
| Table de routage | `show ip route` sur le routeur | Trois réseaux directement connectés (code C) | Conforme (capture de la page Partie A) | Réalisé |
| ACL Invités vers Admin | `ping` du VLAN 30 vers le VLAN 10 | Pas de réponse | « Destination host unreachable » (capture de la page Partie A) | Réalisé |

### Partie A — seconde maquette

| Test | Commande ou action | Résultat attendu | Résultat obtenu | Statut |
|---|---|---|---|---|
| Appareil non autorisé | Brancher un autre PC sur Fa0/3 | Port coupé | `Secure-shutdown`, 1 violation | Réalisé |
| Voisinage OSPF | `show ip ospf neighbor` | Voisin à l'état `FULL` | `FULL` | Réalisé |
| Route apprise | `show ip route` | Route `O` vers 192.168.40.0/24 | Conforme | Réalisé |
| IPv6 entre deux VLAN | `ping 2001:db8:0:20::21` depuis PC0 | Réponse | 4 réponses sur 4 | Réalisé |

### Partie B — pfSense et Zabbix (VirtualBox)

| Test | Commande ou action | Résultat attendu | Résultat obtenu | Statut |
|---|---|---|---|---|
| Accès à l'interface web de pfSense | Ouvrir http://192.168.56.254 depuis le PC hôte | Page de connexion | Accessible | Réalisé |
| Supervision SNMP | Hôte pfSense dans Zabbix | Disponibilité en vert | En vert, métriques en direct (captures de la page Partie B) | Réalisé |
| Règle de blocage ICMP | `ping 8.8.8.8` depuis Zabbix | Aucune réponse, blocage journalisé | Bloqué, 4 entrées au journal ([détails](regles-pfsense.md)) | Réalisé |
| Blocage Telnet / SMTP | `timeout 5 bash -c 'echo > /dev/tcp/1.1.1.1/23'` (et 25, et 80) | 23 et 25 bloqués, 80 ouvert | Conforme, 12 entrées au journal | Réalisé |
| Accès SSH restreint (partie A) | `ssh` depuis PC0 (VLAN 10) puis PC1 (VLAN 20) | Accepté, puis refusé | Conforme | Réalisé |
| Sortie vers Internet | HTTP vers 1.1.1.1 depuis Zabbix ; `ping 8.8.8.8` depuis pfSense | Accès fonctionnel | HTTP : « 301 Moved Permanently » ; ping depuis pfSense : 0 % de perte. Ping depuis Zabbix : 100 % de perte, **cause non confirmée** (constat fait avant la règle de blocage ICMP, qui bloque désormais ce ping volontairement) | Partiel |
| Résolution DNS d'un nom Internet | `nslookup` d'un nom public depuis CLIENT01 | Nom résolu (DC01 → redirecteur pfSense) | Nom résolu | Réalisé |

### Partie C — Windows Server et Active Directory (VirtualBox)

| Test | Commande ou action | Résultat attendu | Résultat obtenu | Statut |
|---|---|---|---|---|
| Connectivité de DC01 | `ping` vers pfSense et Zabbix | Réponse | 0 % de perte | Réalisé |
| Bail de Zabbix après la bascule DHCP | `Get-DhcpServerv4Lease` sur DC01 | 192.168.56.104, réservation active | `ActiveReservation` ; pfSense toujours supervisé | Réalisé |
| Configuration DHCP du client | `ipconfig` sur CLIENT01 | Adresse .100 à .150, passerelle .254, suffixe `lab.internal` | 192.168.56.100 | Réalisé |
| Résolution du nom du contrôleur | `ping dc01.lab.internal` depuis CLIENT01 | Nom résolu | Résolu en 192.168.56.10 | Réalisé |
| Port LDAP de DC01 | `Test-NetConnection 192.168.56.10 -Port 389` | `True` | `True` après correction ([problème 11](problemes-resolus.md)) | Réalisé |
| Jonction au domaine | `Add-Computer` puis redémarrage | Connexion au domaine LAB proposée | « Sign in to: LAB » | Réalisé |
| GPO lecteur R: | Session `rh01` | Lecteur R: monté, écriture possible | Conforme | Réalisé |
| GPO Panneau de configuration | `control` dans la session `inv01` | Accès refusé | Message « Restrictions » | Réalisé |
| Politique de mot de passe | Mot de passe de 6 caractères pour `inv01` | Refusé | Refusé par le domaine | Réalisé |
| Verrouillage de compte | 5 échecs de connexion | Compte verrouillé 15 min | Verrouillé, alerte Zabbix en 42 s | Réalisé |

### Partie D — Sécurité et exploitation

| Test | Commande ou action | Résultat attendu | Résultat obtenu | Statut |
|---|---|---|---|---|
| Site de la DMZ | Ouvrir http://192.168.60.10 depuis le LAN | Page affichée | Conforme | Réalisé |
| Isolement de la DMZ | `nc -zv 192.168.56.10 445` puis `389` depuis SRV-DMZ01 | Délai dépassé | Bloqué et journalisé | Réalisé |
| Accès distant | Ouvrir Zabbix sans puis avec le VPN | Refusé, puis ouvert | Conforme | Réalisé |
| Limites du VPN | Joindre pfSense et DC01 par le tunnel | Bloqué | 74 blocages au journal | Réalisé |
| Double authentification | Mauvais code, puis bon code (Zabbix et SSH) | Refusé, puis accepté | Conforme | Réalisé |
| Ancien SNMP | Requête v2c vers pfSense | Aucune réponse | `Timeout` | Réalisé |
| Restauration | Supprimer un fichier de `/etc`, le reprendre dans l'archive | Fichier revenu | Conforme | Réalisé |
| Ansible | Lancer le playbook deux fois | Second passage sans changement | `changed=0` | Réalisé |

### Partie E — SIEM Wazuh

| Test | Commande ou action | Résultat attendu | Résultat obtenu | Statut |
|---|---|---|---|---|
| Agents Wazuh | Liste des agents dans la console | DC01 et SRV-DMZ01 actifs | 2 agents actifs | Réalisé |
| Journaux de pfSense | `nc -zvw1 192.168.56.10 440-446` depuis SRV-DMZ01 | 7 blocages visibles dans Wazuh | 7 sur 7 | Réalisé |
| Scan interne | `nmap 192.168.56.0/24` depuis la machine de test | Alerte Wazuh | Détecté par la sonde Suricata, règle 100202, niveau 10 | Réalisé |
| Force brute SSH | Mots de passe faux en série sur WAZUH01 | Alerte de force brute | Règle 5712, niveau 10 | Réalisé |
| Scan puis force brute (corrélation) | Scan, puis mots de passe SSH, même adresse | Une seule alerte de niveau 13 | Règle 100210, « Attaque en 2 temps », suivie du blocage | Réalisé |
| Compte administrateur | `net user` puis `net group "Domain Admins"` sur DC01 | Alerte | Règle 60159, niveau 12 ; compte supprimé | Réalisé |
| Antivirus coupé | `Set-MpPreference -DisableRealtimeMonitoring $true` sur DC01 | Alerte | Règle 62152, niveau 5 ; protection réactivée | Réalisé |
| Blocage automatique | Force brute SSH, puis `iptables -L INPUT -n` | Adresse bloquée | Règle `DROP` posée à 13:03:09 | Réalisé |
| Levée du blocage | Même commande 10 minutes après | Règle disparue | Retirée à 13:13:10 | Réalisé |

Les preuves en images sont dans la [partie D](partie-d-securite-exploitation.md) et la [partie E](partie-e-siem-wazuh.md), et les tests d'alerte dans [Détection et incidents](detection-et-incidents.md).

## Supervision Zabbix

### Situation actuelle

L'appliance Zabbix 7.0 LTS supervise DC01, CLIENT01, SRV-DMZ01 et ADMIN01 avec un agent, et pfSense avec le modèle « PFSense by SNMP ». Les échanges avec pfSense sont passés de SNMP v2c à **SNMPv3 chiffré** ; les secrets sont stockés dans des macros de type « texte secret », et pfSense n'écoute le SNMP que sur le LAN. Les journaux de pfSense arrivent aussi dans Zabbix.

### Le tableau de bord

Le tableau de bord « Homelab - Supervision » répond à deux questions, une par page.

**Page 1 : est-ce que tout fonctionne ?** Une case par machine, verte si elle répond, rouge sinon. En dessous : la charge du processeur, de la mémoire et du disque, les problèmes en cours et le trafic vu par pfSense.

![Vue d'ensemble : les six machines supervisées répondent](img/103-zabbix-vue-ensemble.png)

**Page 2 : est-ce que quelqu'un essaie d'entrer ?** L'historique des alertes graves, les comptes verrouillés, le temps de réponse de pfSense et les dernières connexions bloquées. Les quatre lignes du bas viennent des tests du 29 décembre : la machine de test (192.168.56.101) est bloquée sur les ports 23 et 25.

![Sécurité : alertes graves, comptes verrouillés et connexions bloquées](img/104-zabbix-securite.png)

<details>
<summary>Première version, en SNMP v2c, limitée à pfSense</summary>

![Premier tableau de bord Zabbix](img/01-dashboard-zabbix.jpg)

![Hôte pfSense disponible en SNMP](img/05-zabbix-snmp-vert.jpg)

</details>

### Alerte de disponibilité

Le déclencheur « Unavailable by ICMP ping » est passé en **PROBLEM** puis en **RESOLVED** (12 minutes) lorsque la règle de blocage ICMP a coupé, puis rétabli, le ping de Zabbix vers pfSense. Cet épisode a servi de test réel de l'alerte ; un arrêt volontaire de la VM n'a donc pas été nécessaire.

![Alerte PROBLEM](img/11-zabbix-alerte-probleme.jpg)

![Alerte RESOLVED](img/14-zabbix-alerte-resolved.jpg)

### Limites

- Pas d'alerte sur la charge processeur de pfSense : le modèle utilisé n'en fournit pas par défaut. Les machines Windows et Linux, elles, en ont une.
- En SNMPv3, certains compteurs propres au pare-feu, comme le nombre de connexions suivies, ne remontent plus. Le nouveau tableau de bord ne les utilise pas.
- WAZUH01 et la machine de test ne sont pas supervisées par Zabbix.

### Bonne pratique

La communauté SNMP par défaut est connue de tout le monde. Même dans un lab, utiliser une valeur personnalisée, jamais publiée, ou mieux : passer en SNMPv3.
