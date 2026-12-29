# Configuration Wazuh

Extraits de la configuration de WAZUH01. Ils ne contiennent aucun mot de passe.

## Lire les journaux de pfSense

| Fichier | Rôle | Emplacement sur le serveur |
|---|---|---|
| [`pfsense_lab_decoders.xml`](pfsense_lab_decoders.xml) | Lire les journaux du pare-feu, qui arrivent sans nom de machine | `/var/ossec/etc/decoders/` |
| [`pfsense_lab_rules.xml`](pfsense_lab_rules.xml) | Créer une alerte pour chaque connexion bloquée | `/var/ossec/etc/rules/` |

## Lire les alertes de Suricata (sonde réseau)

| Fichier | Rôle | Emplacement |
|---|---|---|
| [`suricata-regle-scan-lab.rules`](suricata-regle-scan-lab.rules) | Règle Suricata (sur pfSense) qui repère un scan de ports interne | pfSense : règles personnalisées de Suricata |
| [`suricata_lab_decoders.xml`](suricata_lab_decoders.xml) | Lire les alertes de Suricata envoyées en syslog (nom, priorité, adresses) | `/var/ossec/etc/decoders/` |
| [`suricata_lab_rules.xml`](suricata_lab_rules.xml) | Alerter sur une alerte IDS, un scan, puis **relier un scan à une force brute** venus de la même adresse | `/var/ossec/etc/rules/` |

## Réagir automatiquement

| Fichier | Rôle | Emplacement |
|---|---|---|
| [`blocage-automatique.xml`](blocage-automatique.xml) | Bloquer 10 minutes une adresse qui essaie des mots de passe SSH ou qui enchaîne scan puis force brute | À ajouter à la fin de `/var/ossec/etc/ossec.conf` |

Avant toute modification : copier `ossec.conf`. Après : redémarrer `wazuh-manager` et vérifier qu'il est `active`.

Le blocage a besoin de l'outil `iptables` sur la machine protégée. Il n'est pas présent par défaut sur la machine virtuelle officielle de Wazuh :

```bash
sudo dnf install -y iptables
```

Explications et preuves : [partie E](../../docs/partie-e-siem-wazuh.md).
