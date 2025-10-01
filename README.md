🧱 Proxmox CT Updater

Automatisez les mises à jour de vos conteneurs LXC sur Proxmox VE.
Développé par HG Hosting — simplicité, stabilité, scalabilité.

------------------------------------------------------------

🔍 Présentation

Proxmox CT Updater est un script Bash conçu pour automatiser la mise à jour de tous vos conteneurs LXC sous Proxmox VE.

Il inclut :
- Un assistant de configuration interactif au premier lancement
- Une planification automatique (cron ou systemd timer)
- Un mode dry-run
- Une gestion start/stop des conteneurs arrêtés
- Des logs détaillés par conteneur
- Une installation et reconfiguration en une seule commande

------------------------------------------------------------

🧩 Fonctionnalités

| Fonction | Description |
|----------|--------------|
| 🕐 Planification automatique | Par défaut, chaque 1er du mois à 02:00 (modifiable) |
| ⚙️ Assistant de configuration | Choix du jour, de l’heure, des CT inclus/exclus, mode dry-run, verbosité |
| 🔁 Démarrage/arrêt automatique | Lance temporairement les CT stoppés si souhaité |
| 🔍 Détection automatique du gestionnaire de paquets | Gère apt, dnf, apk, pacman, zypper |
| 📜 Logs complets | Fichiers séparés par CT + log global |
| 🧠 Modes d’exécution | --install, --configure, --dry-run, --list |
| 🧰 Alternative systemd | Service & timer fournis en complément de cron |

------------------------------------------------------------

🧱 Arborescence du projet

```bash
proxmox-ct-updater/
├── README.md
├── LICENSE
├── scripts/
│   └── proxmox-ct-update.sh
└── systemd/
    ├── proxmox-ct-update.service
    └── proxmox-ct-update.timer
```

------------------------------------------------------------

⚡ Installation rapide (cron)

sudo install -m 755 scripts/proxmox-ct-update.sh /usr/local/sbin/proxmox-ct-update.sh
sudo /usr/local/sbin/proxmox-ct-update.sh

Le premier lancement lance l’assistant et crée /etc/cron.d/proxmox-ct-update

Réinstaller le cron sans repasser par l’assistant :
sudo /usr/local/sbin/proxmox-ct-update.sh --install

------------------------------------------------------------

🕓 Alternative : Systemd Timer

sudo install -m 644 systemd/proxmox-ct-update.service /etc/systemd/system/
sudo install -m 644 systemd/proxmox-ct-update.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now proxmox-ct-update.timer

Horaire par défaut : le 1er de chaque mois à 02:00

Lancer manuellement :
sudo systemctl start proxmox-ct-update.service

------------------------------------------------------------

⚙️ Configuration

Fichier : /etc/proxmox-ct-update.conf

Ce fichier est créé automatiquement lors de la première exécution.

| Clé | Description | Exemple |
|-----|--------------|----------|
| SCHEDULE_DOM | Jour du mois | 1 |
| SCHEDULE_HOUR | Heure (0–23) | 2 |
| SCHEDULE_MIN | Minute (0–59) | 0 |
| START_STOP | Démarrer/arrêter les CT stoppés (yes/no) | yes |
| EXCLUDE_CTS | IDs de CT exclus | "101 103" |
| INCLUDE_CTS | IDs à inclure uniquement (vide = tous) | "100 102" |
| DRY_RUN | Simulation sans exécution | no |
| VERBOSE | Logs détaillés | yes |

Relancer l’assistant :
sudo /usr/local/sbin/proxmox-ct-update.sh --configure

------------------------------------------------------------

🚀 Utilisation

| Commande | Description |
|----------|--------------|
| sudo proxmox-ct-update.sh | Lance les mises à jour selon la config |
| sudo proxmox-ct-update.sh --dry-run | Simule sans appliquer |
| sudo proxmox-ct-update.sh --list | Liste les CT disponibles |
| sudo proxmox-ct-update.sh --install | (Ré)installe la planification |
| sudo proxmox-ct-update.sh --configure | Rejoue l’assistant |
| sudo proxmox-ct-update.sh --help | Aide rapide |

------------------------------------------------------------

🧠 Gestionnaires de paquets pris en charge

| Distribution | Commande utilisée |
|---------------|-------------------|
| Debian / Ubuntu | apt-get update && dist-upgrade |
| Fedora / Rocky | dnf -y upgrade |
| Alpine | apk update && apk upgrade --available |
| Arch Linux | pacman -Syu --noconfirm |
| openSUSE | zypper -n refresh && zypper -n update |

------------------------------------------------------------

📜 Logs

| Type | Emplacement |
|------|--------------|
| Log global | /var/log/proxmox-ct-update.log |
| Par CT | /var/log/proxmox-ct-update.d/<CTID>.log |

La verbosité est contrôlée par VERBOSE=yes|no

------------------------------------------------------------

🧹 Désinstallation

sudo rm -f /etc/cron.d/proxmox-ct-update
sudo rm -f /etc/proxmox-ct-update.conf
sudo rm -f /usr/local/sbin/proxmox-ct-update.sh
sudo rm -rf /var/log/proxmox-ct-update.d
sudo rm -f /var/log/proxmox-ct-update.log

Pour la version systemd :
sudo systemctl disable --now proxmox-ct-update.timer
sudo rm -f /etc/systemd/system/proxmox-ct-update.{service,timer}
sudo systemctl daemon-reload

------------------------------------------------------------

📄 Licence

Ce projet est distribué sous licence MIT.
Consultez le fichier LICENSE pour plus d’informations.

------------------------------------------------------------

HG Hosting — Hébergement, développement et infrastructure.
https://hg-hosting.com
