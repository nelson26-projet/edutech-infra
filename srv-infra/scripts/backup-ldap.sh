#!/bin/bash
# Sauvegarde chiffree de l'annuaire OpenLDAP

set -e

DEST=/var/backups/edutech
LOG=/var/log/edutech-backup.log
PASS=/root/.backup-passphrase
DATE=$(date +%Y%m%d-%H%M%S)
TMP=$(mktemp -d)

log() { echo "$(date '+%F %T') $1" >> $LOG; }
trap 'log "ERREUR : la sauvegarde LDAP a échoué"; rm -rf $TMP' ERR

mkdir -p $DEST
log "Début de la sauvegarde LDAP"

slapcat -n 0 > $TMP/config.ldif         # configuration de slapd
slapcat -n 1 > $TMP/data.ldif           # données de l'annuaire

tar cf - -C $TMP . | gpg --batch --yes --symmetric --cipher-algo AES256 \
    --pinentry-mode loopback --passphrase-file $PASS -o $DEST/ldap-$DATE.tar.gpg
log "Archive chiffrée : $DEST/ldap-$DATE.tar.gpg"

find $DEST -name "ldap-*.gpg" -mtime +7 -delete

rm -rf $TMP
log "Sauvegarde LDAP terminée avec succès"
