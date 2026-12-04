#!/bin/bash
# Écrit l'état des conteneurs dans un fichier lu par Node Exporter

DIR=/var/lib/prometheus/node-exporter
OUT=$DIR/containers.prom

cd /home/nelson/stack

{
  echo "# HELP edutech_container_up 1 si le conteneur tourne, 0 sinon"
  echo "# TYPE edutech_container_up gauge"
  for svc in $(docker compose config --services); do
    if [ -n "$(docker compose ps --status running -q $svc)" ]; then
      etat=1
    else
      etat=0
    fi
    echo "edutech_container_up{service=\"$svc\"} $etat"
  done
} > $OUT.tmp

mv $OUT.tmp $OUT        # écriture atomique : Node Exporter ne lit jamais un fichier à moitié écrit
