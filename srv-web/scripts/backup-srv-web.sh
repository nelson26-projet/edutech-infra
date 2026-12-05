#!/bin/bash
# Sauvegarde chiffree de srv-web : base de donnees, volume Docker et configuration

set -e                                  # le script s'arrete a la premiere erreur

STACK=/home/nelson/stack
DEST=/var/backups/edutech
LOG=/var/log/edutech-backup.log
PASS=/root/.backup-passphrase
DATE=$(date +%Y%m%d-%H%M%S)
TMP=$(mktemp -d)                        # dossier temporaire

log() { echo "$(date '+%F %T') $1" >> $LOG; }

# Si une commande échoue : on l'écrit dans le journal et on nettoie
trap 'log "ERREUR : la sauvegarde a échoué"; rm -rf $TMP' ERR

mkdir -p $DEST
log "Début de la sauvegarde"

# 1. Dump de la base de données
cd $STACK
source .env
docker compose exec -T db pg_dump -U $POSTGRES_USER -d $POSTGRES_DB --clean --if-exists > $TMP/db.sql
log "Base de données exportée"

# 2. Volume Docker de la base
tar czf $TMP/volume.tar.gz -C /var/lib/docker/volumes/edutech_db_data/_data .
log "Volume Docker archivé"

# 3. Configuration (compose, nginx, certificats, .env)
tar czf $TMP/config.tar.gz -C /home/nelson stack
log "Configuration archivée"

# 4. Chiffrement AES-256
tar cf - -C $TMP . | gpg --batch --yes --symmetric --cipher-algo AES256 \
    --pinentry-mode loopback --passphrase-file $PASS -o $DEST/srv-web-$DATE.tar.gpg
log "Archive chiffrée : $DEST/srv-web-$DATE.tar.gpg"

# 5. Rotation : on garde 7 jours
find $DEST -name "srv-web-*.gpg" -mtime +7 -delete
log "Anciennes sauvegardes supprimées"

rm -rf $TMP
log "Sauvegarde terminée avec succès"
