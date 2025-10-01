<h1 align="center" style="color:#dc143c;">Proxmox CT Updater — HG Hosting</h1>

<p align="center"><strong>Mises à jour mensuelles des conteneurs LXC (Proxmox VE) — configurables, traçables, et relançables en une commande.</strong></p>

---

## Caractéristiques

- Mise à jour de tous les CT LXC via `pct` (apt, dnf, apk, pacman, zypper gérés automatiquement).
- Assistant de configuration au premier lancement (jour/heure, inclusion/exclusion, dry-run, verbosité).
- Planification par **cron** (par défaut le 1er du mois à 02:00) ou alternative **systemd timer**.
- Redémarrage temporaire des CT stoppés si souhaité (start/stop).
- Exécution manuelle, **en une commande**, de l'installation/planification : `--install`.
- Logs détaillés par CT et log global.

---

## Arborescence

```
proxmox-ct-updater/
├─ README.md
├─ scripts/
│  └─ proxmox-ct-update.sh
└─ systemd/
   ├─ proxmox-ct-update.service
   └─ proxmox-ct-update.timer
```

---

## Installation rapide (cron par défaut)

```bash
sudo install -m 755 scripts/proxmox-ct-update.sh /usr/local/sbin/proxmox-ct-update.sh
sudo /usr/local/sbin/proxmox-ct-update.sh
```

- Le premier lancement ouvre l’assistant et crée `/etc/cron.d/proxmox-ct-update` avec l’horaire choisi.
- Pour réinstaller la planification **sans repasser par l’assistant** :
```bash
sudo /usr/local/sbin/proxmox-ct-update.sh --install
```

---

## Alternative : systemd timer

```bash
sudo install -m 644 systemd/proxmox-ct-update.service /etc/systemd/system/proxmox-ct-update.service
sudo install -m 644 systemd/proxmox-ct-update.timer /etc/systemd/system/proxmox-ct-update.timer
sudo systemctl daemon-reload
sudo systemctl enable --now proxmox-ct-update.timer
```

- Horaire par défaut : `OnCalendar=*-*-01 02:00:00` (le 1er à 02:00).
- Pour lancer immédiatement un run planifié :
```bash
sudo systemctl start proxmox-ct-update.service
```

---

## Configuration

Un fichier sera créé automatiquement : `/etc/proxmox-ct-update.conf`

Clés supportées :
- `SCHEDULE_DOM` (jour du mois, ex `1`)
- `SCHEDULE_HOUR` (0–23, ex `2`)
- `SCHEDULE_MIN` (0–59, ex `0`)
- `START_STOP` (`yes|no`)
- `EXCLUDE_CTS` (`"101 103"`)
- `INCLUDE_CTS` (`"100 102"`, vide = tous)
- `DRY_RUN` (`yes|no`)
- `VERBOSE` (`yes|no`)

Relancer l’assistant à tout moment :
```bash
sudo /usr/local/sbin/proxmox-ct-update.sh --configure
```

---

## Utilisation

- Lancer une mise à jour immédiate :
```bash
sudo /usr/local/sbin/proxmox-ct-update.sh
```
- Simuler sans appliquer :
```bash
sudo /usr/local/sbin/proxmox-ct-update.sh --dry-run
```
- Lister les CT :
```bash
sudo /usr/local/sbin/proxmox-ct-update.sh --list
```
- Réinstaller/actualiser la planification à partir de la conf existante :
```bash
sudo /usr/local/sbin/proxmox-ct-update.sh --install
```

---

## Logs

- Global : `/var/log/proxmox-ct-update.log`
- Par CT : `/var/log/proxmox-ct-update.d/<CTID>.log`

---

## Notes

- Testé avec Proxmox VE (require: binaire `pct` sur l’hôte).
- Le script ne fait aucun `reboot` des CT. Il applique les mises à jour selon le gestionnaire détecté.
- Pour limiter le scope, utilisez `INCLUDE_CTS`. Pour exclure des CT sensibles, utilisez `EXCLUDE_CTS`.

---

<p align="center"><i>HG Hosting — simplicité, stabilité, scalabilité.</i></p>
