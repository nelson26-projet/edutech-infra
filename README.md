# EduTech Campus : Infrastructure Linux & DevSecOps

Projet d'Administration des réseaux (420-3R4-VL), Cégep de Valleyfield, session A26.
Plateforme d'hébergement sécurisée avec observabilité, entièrement virtualisée sous VirtualBox (Ubuntu Server).

**Équipe :** Bitnuni Nelson Nana

---

## 1. Architecture

```
                         Internet / réseau du Cégep
                                    │ (NAT VirtualBox)
                              ┌─────┴─────┐
                              │   gw-fw   │  routeur, pare-feu nftables, NAT,
                              │ (bastion) │  SSH durci, Fail2ban, DHCP
                              └─┬────┬────┬┘
              DMZ 10.10.10.0/24 │    │    │ MGMT 10.10.30.0/24
                     ┌──────────┘    │    └──────────┐
               ┌─────┴─────┐         │         ┌─────┴─────┐
               │  srv-web  │         │         │  srv-mon  │
               │ .10       │         │         │ .10       │
               │ Docker,   │         │         │ Prometheus│
               │ Nginx TLS │         │         │ Grafana   │
               └───────────┘         │         └───────────┘
                          LAN 10.10.20.0/24
                     ┌───────────────┴───────────────┐
               ┌─────┴─────┐                   ┌─────┴─────┐
               │ srv-infra │                   │client-lan │
               │ .10       │                   │ DHCP .100+│
               │ BIND9,    │                   │ poste de  │
               │ OpenLDAP, │                   │ test      │
               │ Samba,    │                   └───────────┘
               │ CUPS      │
               └───────────┘
```

| Machine | Zone | Adresse | Rôle |
|---|---|---|---|
| gw-fw | WAN / DMZ / LAN / MGMT | 10.10.10.1 · 10.10.20.1 · 10.10.30.1 | Routeur, pare-feu, bastion SSH, DHCP |
| srv-infra | LAN | 10.10.20.10 | DNS BIND9, OpenLDAP (TLS), Samba, CUPS |
| srv-web | DMZ | 10.10.10.10 | Docker Compose, reverse proxy Nginx (HTTPS) |
| srv-mon | MGMT | 10.10.30.10 | Prometheus, Grafana |
| client-lan | LAN | DHCP (.100 à .199) | Poste de test |

Domaine interne : `edutech.local`.

## 2. Matrice des flux (pare-feu gw-fw)

Politique par défaut : **tout est refusé**. Seuls les flux ci-dessous sont autorisés.

| Source | Destination | Flux autorisé |
|---|---|---|
| Hôte (WAN) | gw-fw | SSH (22), uniquement pour le labo |
| MGMT | gw-fw | SSH (22), métriques (9100) |
| LAN, DMZ, MGMT | gw-fw | DHCP (UDP 67) |
| LAN | WAN | Tout (mises à jour, Internet) |
| LAN | DMZ | HTTP/HTTPS (80, 443) |
| DMZ | WAN | HTTP, HTTPS, DNS (mises à jour) |
| DMZ | srv-infra | DNS (53) |
| MGMT | Toutes zones | Tout (administration et supervision) |

## 3. Les cinq piliers

| Pilier | Contenu | Dossier |
|---|---|---|
| 1. Réseau et sécurité | Netplan, nftables, SSH par clés rsa, Fail2ban, BIND9, DHCP | `gw-fw/`, `srv-infra/bind9/` |
| 2. Identités et stockage | OpenLDAP (DIT, TLS), SSSD/PAM, Samba (groupes LDAP) | `srv-infra/`, `client-lan/` |
| 3. Conteneurs et proxy | Docker Compose (portail, API, PostgreSQL), Nginx HTTPS/HTTP2 | `srv-web/` |
| 4. Automatisation et PRA | Scripts Bash de sauvegarde chiffrée (GPG AES-256), cron, logrotate | `scripts/`, `srv-*/scripts/` |
| 5. Observabilité | Node Exporter, Prometheus, Grafana, règles d'alerte | `srv-mon/`, `srv-web/monitoring/` |

## 4. Structure du dépôt

```
edutech-infra/
├── README.md
├── docs/            # guide d'exploitation, schémas, commandes de test
├── gw-fw/           # netplan, nftables, ssh, fail2ban, dhcp
├── srv-infra/       # bind9, ldap (+tls), samba, scripts
├── srv-web/         # docker-compose.yml, nginx, portail, api, db, scripts
├── srv-mon/         # prometheus, grafana, alertes
└── scripts/         # scripts communs
```

## 5. Ordre de déploiement

1. **gw-fw** : interfaces (Netplan), routage, nftables, durcissement SSH, Fail2ban, DHCP.
2. **srv-infra** : IP statique, BIND9, OpenLDAP puis TLS, Samba.
3. **client-lan** : DHCP, confiance envers l'autorité, SSSD/PAM.
4. **srv-web** : Docker, pile Compose, certificat et Nginx.
5. **srv-mon** : Prometheus, Grafana, alertes. Node Exporter sur les 4 machines.
6. **Sauvegardes** : scripts et cron sur srv-web et srv-infra.

Le détail pas à pas se trouve dans `docs/guide-exploitation.pdf`.

## 6. Secrets : ce qui n'est PAS dans le dépôt

Le `.gitignore` bloque les clés privées (`*.key`, `id_ed25519*`), les fichiers `.env`, les archives de sauvegarde et les journaux. Les fichiers `.env.example` et les LDIF contiennent des valeurs `A_REMPLACER`.

| Secret | Où il vit |
|---|---|
| Phrase secrète des sauvegardes | `/root/.backup-passphrase` (root, 600) et copie hors VM |
| Clé de l'autorité interne (`ca.key`) | Hors du serveur LDAP et hors du dépôt |
| Mots de passe de la base et de Grafana | `.env` (600) |

## 7. Tests de validation

| Test | Commande | Résultat attendu |
|---|---|---|
| SSH par clé uniquement | `ssh -p 2222 -o PubkeyAuthentication=no nelson@127.0.0.1` | Permission denied |
| Root refusé | `ssh -p 2222 root@127.0.0.1` | Permission denied |
| Bannissement Fail2ban | 4 échecs depuis client-lan, puis `fail2ban-client status sshd` | IP bannie |
| DHCP | `ip -br addr` sur client-lan | 10.10.20.100 à .199 |
| DNS | `dig @10.10.20.10 www.edutech.local +short` | srv-web, puis 10.10.10.10 |
| LDAP/TLS | `ldapsearch -x -H ldaps://srv-infra.edutech.local "(uid=pprof)" dn` | DN de pprof |
| Session LDAP | `su - pprof` sur client-lan | Session ouverte |
| Samba cloisonné | `smbclient //srv-infra.edutech.local/techniques -U eetud` | ACCESS_DENIED |
| HTTPS | `curl -sSI https://www.edutech.local` | HTTP/2 200 et en-têtes de sécurité |
| Rate limiting | 40 requêtes rapides | Mélange de 200 et de 429 |
| Isolation Docker | `docker compose exec portail ping -c1 db` | bad address |
| Sauvegarde | `sudo /usr/local/sbin/backup-srv-web.sh` | Archive `.gpg` et journal |
| Alerte conteneur | `docker compose stop portail` | Alerte `ConteneurArrete` |

## 8. Limites connues et améliorations

- Les sauvegardes sont stockées sur la machine qui les produit : en production, elles seraient copiées vers un autre serveur.
- Les mots de passe Samba sont distincts de ceux de LDAP (pas de schéma Samba dans l'annuaire).
- L'autorité de certification est interne : chaque poste doit importer `ca.crt`.
- Les forwarders DNS de BIND dépendent du réseau amont (le DNS externe est filtré sur le réseau du Cégep).
- cAdvisor n'identifiait pas les conteneurs avec la version de Docker utilisée : l'état des conteneurs est publié par un script via le *textfile collector* de Node Exporter.


## 9. Contributions

| Étudiant | Responsabilités |
|---|---|
| Bithuni Nelson | Socle réseau, pare-feu, DNS/DHCP, LDAP, SSSD, Samba, CUPS, Docker Compose, Nginx TLS, sauvegardes, Prometheus/Grafana |


L'historique des commits (`git log --graph --oneline --all`)
