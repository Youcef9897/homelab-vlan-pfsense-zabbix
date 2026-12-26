#!/bin/sh
# Ouvre à la main la session SSH vers SRV-DMZ01 (clé + code TOTP) et la garde 30 minutes.
# Ansible réutilise ensuite cette session : la double authentification n'est jamais contournée.
hote=192.168.60.10
compte=admindmz
mkdir -p ~/.ansible/cp
ssh -i ~/.ssh/ansible -M -S ~/.ansible/cp/"$hote"-22-"$compte" -o ControlPersist=30m -f -N "$compte@$hote" \
  && echo "Session ouverte pour 30 minutes vers $hote. Ansible peut être lancé."
