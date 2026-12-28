# Configuration Wazuh

Extraits de la configuration de WAZUH01. Ils ne contiennent aucun mot de passe.

| Fichier | Rôle | Emplacement sur le serveur |
|---|---|---|
| [`pfsense_lab_decoders.xml`](pfsense_lab_decoders.xml) | Lire les journaux de pfSense, qui arrivent sans nom de machine | `/var/ossec/etc/decoders/` |
| [`pfsense_lab_rules.xml`](pfsense_lab_rules.xml) | Créer une alerte pour chaque connexion bloquée | `/var/ossec/etc/rules/` |
| [`blocage-automatique.xml`](blocage-automatique.xml) | Bloquer 10 minutes une adresse qui essaie des mots de passe SSH | À ajouter à la fin de `/var/ossec/etc/ossec.conf` |

Avant toute modification : copier `ossec.conf`. Après : redémarrer `wazuh-manager` et vérifier qu'il est `active`.

Le blocage a besoin de l'outil `iptables` sur la machine protégée. Il n'est pas présent par défaut sur la machine virtuelle officielle de Wazuh :

```bash
sudo dnf install -y iptables
```

Explications et preuves : [partie E](../../docs/partie-e-siem-wazuh.md).
