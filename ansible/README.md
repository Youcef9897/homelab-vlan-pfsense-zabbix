# Ansible : état de base des machines Linux

Ce playbook décrit l'état attendu de deux machines du lab. Il le contrôle, et le rétablit si un réglage a changé. Il se lance depuis ADMIN01, une machine réservée à l'administration.

| Machine | Ce qui est rétabli | Ce qui est seulement contrôlé |
|---|---|---|
| Les deux | Fuseau horaire | SSH sans mot de passe, agent Zabbix en marche |
| SRV-DMZ01 (Debian 13) | Pare-feu, serveur web, mises à jour automatiques | Double authentification SSH, site joignable |
| Zabbix (Rocky Linux 8) | Services de supervision et d'heure | Mises à jour automatiques, interface web |

La configuration SSH et la double authentification ne sont **jamais modifiées** par le playbook : une erreur à cet endroit pourrait couper l'accès aux machines.

## Utilisation

```bash
./ouvrir-session-dmz.sh                  # clé + code à usage unique, session gardée 30 minutes
ansible all -m ping -K                   # les deux machines répondent
ansible-playbook site.yml -K --check     # essai à blanc, rien n'est modifié
ansible-playbook site.yml -K             # application
ansible-playbook site.yml -K             # second passage : changed=0
```

`-K` demande le mot de passe `sudo` au clavier. **Aucun mot de passe ni aucune clé ne figure dans ce dossier.**

## Fichiers

| Fichier | Rôle |
|---|---|
| [`site.yml`](site.yml) | Le playbook |
| [`inventaire.yml`](inventaire.yml) | Les machines et la façon de s'y connecter |
| [`ansible.cfg`](ansible.cfg) | Réglages, dont la réutilisation de la session SSH |
| [`ouvrir-session-dmz.sh`](ouvrir-session-dmz.sh) | Ouvre la session vers la DMZ sans contourner la double authentification |

Le résultat en images est dans la [partie D](../docs/partie-d-securite-exploitation.md#9-ansible--la-configuration-décrite-comme-du-code).
