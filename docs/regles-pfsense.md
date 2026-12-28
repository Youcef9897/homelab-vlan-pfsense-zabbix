# Règles de filtrage pfSense

**Navigation :** [Accueil](../README.md) · [Partie A](partie-a-vlan.md) · [Partie B](partie-b-pfsense-zabbix.md) · [Partie C](partie-c-windows-server.md) · [Partie D](partie-d-securite-exploitation.md) · [Partie E](partie-e-siem-wazuh.md) · [Détection et incidents](detection-et-incidents.md) · [Adressage](plan-adressage.md) · Règles pfSense · [Tests](tests-et-supervision.md) · [Problèmes résolus](problemes-resolus.md) · [Étapes](feuille-de-route.md)

pfSense évalue les règles **de haut en bas** et applique la première qui correspond. L'ordre ci-dessous est donc voulu.

## Règles en place (interface LAN)

| # | Action | Protocole | Source | Destination | Description | Journalisée |
|---|---|---|---|---|---|---|
| 1 | Autoriser | * | * | LAN Address (80) | Règle anti-verrouillage (générée par pfSense) | Non |
| 2 | Bloquer | TCP | LAN | alias `PORTS_INTERDITS` | Blocage Telnet et SMTP sortants | Oui |
| 3 | Autoriser | ICMP (echo request) | LAN | This Firewall | Ping autorisé vers pfSense | Non |
| 4 | Bloquer | ICMP (tous types) | LAN | Tous | Ping bloqué vers le reste du réseau | Oui |
| 5 | Autoriser | IPv4 / IPv6 | LAN | Tous | Règles « Default allow LAN » | Non |

L'alias `PORTS_INTERDITS` regroupe les ports **23 (Telnet)** et **25 (SMTP)**.

![Règles finales du LAN](img/18-pfsense-regles-finales.jpg)

![Alias PORTS_INTERDITS](img/17-pfsense-alias-ports.jpg)

## Pourquoi cet ordre

- Les règles de blocage doivent précéder « Default allow », sinon elles ne sont jamais atteintes (c'était le premier essai : compteur à 0/0 B).
- La règle 3 précède la règle 4 : sans elle, le blocage de l'ICMP coupait aussi le ping de Zabbix vers pfSense et déclenchait une alerte de disponibilité.

## Tests

| Test | Résultat |
|---|---|
| Depuis Zabbix : TCP 80 vers 1.1.1.1 | Passe |
| Depuis Zabbix : TCP 23 et 25 vers 1.1.1.1 | Bloqués (12 entrées dans le journal) |
| Depuis Zabbix : ping vers 8.8.8.8 | Bloqué et journalisé (4 entrées) |
| Depuis Zabbix : ping vers pfSense | Autorisé |

![Console Zabbix : port 80 ouvert, 23 et 25 bloqués](img/19-zabbix-console-telnet-smtp.jpg)

![Journal pfSense : blocages Telnet/SMTP](img/20-pfsense-log-telnet-smtp.jpg)

![Journal pfSense : ping bloqué](img/16-pfsense-log-ping-bloque.jpg)

## Règles de la DMZ

La DMZ a droit au strict nécessaire. Tout ce qui vise pfSense ou le LAN est bloqué et journalisé.

| # | Action | Protocole | Destination | Description | Journalisée |
|---|---|---|---|---|---|
| 1 | Autoriser | TCP 1514 et 1515 | WAZUH01, depuis SRV-DMZ01 seulement | Agent Wazuh vers son serveur | Non |
| 2 | Autoriser | ICMP (echo request) | pfSense | Ping de la passerelle | Non |
| 3 | Autoriser | UDP 53 | pfSense | DNS | Non |
| 4 | Autoriser | UDP 123 | pfSense | Heure (NTP) | Non |
| 5 | Bloquer | Tous | pfSense | La DMZ n'administre pas le pare-feu | Oui |
| 6 | Bloquer | Tous | LAN | **La DMZ ne joint jamais le LAN** (sauf la règle 1) | Oui |
| 7 | Autoriser | TCP 80 et 443 | Internet | Mises à jour | Non |

L'ordre compte : la règle 6 doit passer avant la règle 7, sinon la DMZ pourrait ouvrir les pages web du LAN. La règle 1, ajoutée avec le [SIEM](partie-e-siem-wazuh.md), est la **seule ouverture** de la DMZ vers le LAN : une seule machine de départ, une seule d'arrivée, deux ports.

![Règles de l'interface DMZ](img/98-pfsense-regles-dmz-wazuh.png)

## Règles du VPN

| Interface | Action | Trafic | Journalisée |
|---|---|---|---|
| WAN | Autoriser | UDP 1194 vers l'adresse WAN, en IPv4, depuis le réseau WAN seulement | Oui |
| OpenVPN | Autoriser | 10.8.0.0/24 vers Zabbix, HTTP et HTTPS | Oui |
| OpenVPN | Bloquer | Tout le reste | Oui |

Les tests de ces deux zones sont dans la [partie D](partie-d-securite-exploitation.md).

## Bonne pratique

Exporter la configuration de pfSense avant toute modification, sans jamais la publier telle quelle : elle peut contenir des secrets.
