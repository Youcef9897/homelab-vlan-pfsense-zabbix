#!/bin/sh
# Sauvegarde de /etc sur SRV-DMZ01, lancée chaque nuit à 02:00 par un minuteur systemd.
# Les archives contiennent des fichiers sensibles (comptes, clés SSH) :
# elles ne sont lisibles que par root et ne doivent jamais être publiées.
set -e
umask 077
dossier=/var/backups/etc
jours_gardes=7

mkdir -p "$dossier"
tar -czf "$dossier/etc-$(date +%F).tar.gz" -C / etc
find "$dossier" -name 'etc-*.tar.gz' -mtime +"$jours_gardes" -delete
