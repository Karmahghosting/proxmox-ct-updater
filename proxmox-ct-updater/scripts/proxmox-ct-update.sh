#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_NAME="$(basename "$0")"
CONFIG_FILE="/etc/proxmox-ct-update.conf"
CRON_FILE="/etc/cron.d/proxmox-ct-update"
LOG_DIR="/var/log/proxmox-ct-update.d"
MAIN_LOG="/var/log/proxmox-ct-update.log"
DEFAULT_SCHEDULE_DOM="1"
DEFAULT_SCHEDULE_HOUR="2"
DEFAULT_SCHEDULE_MIN="0"
DEFAULT_START_STOP="yes"
DEFAULT_EXCLUDE_CTS=""
DEFAULT_INCLUDE_CTS=""
DEFAULT_DRY_RUN="no"
DEFAULT_VERBOSE="yes"
die(){ echo "[ERROR] $*" >&2; exit 1; }
log(){ local ts; ts="$(date +"%F %T")"; echo "[$ts] $*" | tee -a "$MAIN_LOG"; }
per_ct_log(){ local ctid="$1"; shift; local ts; ts="$(date +"%F %T")"; echo "[$ts] $*" | tee -a "$LOG_DIR/${ctid}.log"; }
require_root(){ [[ $EUID -eq 0 ]] || die "Lancez en root."; }
require_pve(){ command -v pct >/dev/null 2>&1 || die "pct introuvable sur l’hôte."; }
ensure_dirs(){ mkdir -p "$LOG_DIR"; touch "$MAIN_LOG"; }
write_config(){ cat > "$CONFIG_FILE" <<EOF
SCHEDULE_DOM=${SCHEDULE_DOM}
SCHEDULE_HOUR=${SCHEDULE_HOUR}
SCHEDULE_MIN=${SCHEDULE_MIN}
START_STOP=${START_STOP}
EXCLUDE_CTS="${EXCLUDE_CTS}"
INCLUDE_CTS="${INCLUDE_CTS}"
DRY_RUN=${DRY_RUN}
VERBOSE=${VERBOSE}
EOF
chmod 600 "$CONFIG_FILE"; log "Configuration écrite: $CONFIG_FILE"; }
install_cron(){ cat > "$CRON_FILE" <<EOF
${SCHEDULE_MIN} ${SCHEDULE_HOUR} ${SCHEDULE_DOM} * * root ${BASH:-/bin/bash} /usr/local/sbin/proxmox-ct-update.sh --run-scheduled >> ${MAIN_LOG} 2>&1
EOF
chmod 644 "$CRON_FILE"; log "Cron installé: $CRON_FILE"; }
assistant_config(){ echo "=== Assistant de configuration proxmox-ct-update ==="
read -r -p "Jour du mois [${DEFAULT_SCHEDULE_DOM}]: " SCHEDULE_DOM; SCHEDULE_DOM="${SCHEDULE_DOM:-$DEFAULT_SCHEDULE_DOM}"
read -r -p "Heure (0-23) [${DEFAULT_SCHEDULE_HOUR}]: " SCHEDULE_HOUR; SCHEDULE_HOUR="${SCHEDULE_HOUR:-$DEFAULT_SCHEDULE_HOUR}"
read -r -p "Minute (0-59) [${DEFAULT_SCHEDULE_MIN}]: " SCHEDULE_MIN; SCHEDULE_MIN="${SCHEDULE_MIN:-$DEFAULT_SCHEDULE_MIN}"
read -r -p "Démarrer/arrêter les CT stoppés ? (yes/no) [${DEFAULT_START_STOP}]: " START_STOP; START_STOP="${START_STOP:-$DEFAULT_START_STOP}"
read -r -p "Exclure CT (IDs séparés par espace) : " EXCLUDE_CTS; EXCLUDE_CTS="${EXCLUDE_CTS:-$DEFAULT_EXCLUDE_CTS}"
read -r -p "Inclure uniquement CT (IDs séparés par espace, vide=tous) : " INCLUDE_CTS; INCLUDE_CTS="${INCLUDE_CTS:-$DEFAULT_INCLUDE_CTS}"
read -r -p "Activer dry-run ? (yes/no) [${DEFAULT_DRY_RUN}]: " DRY_RUN; DRY_RUN="${DRY_RUN:-$DEFAULT_DRY_RUN}"
read -r -p "Logs verbeux ? (yes/no) [${DEFAULT_VERBOSE}]: " VERBOSE; VERBOSE="${VERBOSE:-$DEFAULT_VERBOSE}"
write_config; install_cron; echo "Planification: ${SCHEDULE_DOM} à ${SCHEDULE_HOUR}:${SCHEDULE_MIN}"; }
load_config(){ if [[ -f "$CONFIG_FILE" ]]; then source "$CONFIG_FILE"; else SCHEDULE_DOM="$DEFAULT_SCHEDULE_DOM"; SCHEDULE_HOUR="$DEFAULT_SCHEDULE_HOUR"; SCHEDULE_MIN="$DEFAULT_SCHEDULE_MIN"; START_STOP="$DEFAULT_START_STOP"; EXCLUDE_CTS="$DEFAULT_EXCLUDE_CTS"; INCLUDE_CTS="$DEFAULT_INCLUDE_CTS"; DRY_RUN="$DEFAULT_DRY_RUN"; VERBOSE="$DEFAULT_VERBOSE"; assistant_config; fi; }
list_cts(){ pct list | awk 'NR>1 {print $1}'; }
should_process_ct(){ local ctid="$1"
if [[ -n "${INCLUDE_CTS// }" ]]; then for i in $INCLUDE_CTS; do [[ "$ctid" = "$i" ]] && return 0; done; return 1; fi
if [[ -n "${EXCLUDE_CTS// }" ]]; then for e in $EXCLUDE_CTS; do [[ "$ctid" = "$e" ]] && return 1; done; fi
return 0; }
detect_pkg_cmds(){ local ctid="$1"
if pct exec "$ctid" -- sh -lc 'command -v apt-get >/dev/null 2>&1'; then echo 'apt'
elif pct exec "$ctid" -- sh -lc 'command -v dnf >/dev/null 2>&1'; then echo 'dnf'
elif pct exec "$ctid" -- sh -lc 'command -v apk >/dev/null 2>&1'; then echo 'apk'
elif pct exec "$ctid" -- sh -lc 'command -v pacman >/dev/null 2>&1'; then echo 'pacman'
elif pct exec "$ctid" -- sh -lc 'command -v zypper >/dev/null 2>&1'; then echo 'zypper'
else echo 'unknown'; fi; }
update_ct(){ local ctid="$1"; local was_stopped="no"; local pkg; local status; status="$(pct status "$ctid" | awk '{print $2}')"
if [[ "$status" != "running" ]]; then
  if [[ "${START_STOP}" == "yes" ]]; then
    per_ct_log "$ctid" "CT $ctid stoppé → démarrage"
    if [[ "${DRY_RUN}" == "yes" ]]; then per_ct_log "$ctid" "[dry-run] pct start $ctid"; else pct start "$ctid"; fi
    was_stopped="yes"; sleep 3
  else
    per_ct_log "$ctid" "CT $ctid stoppé et START_STOP=no → ignoré"; return 0
  fi
fi
pkg="$(detect_pkg_cmds "$ctid")"; per_ct_log "$ctid" "Package manager: $pkg"
local cmd=""
case "$pkg" in
  apt) cmd="apt-get update && apt-get -y dist-upgrade && apt-get -y autoremove --purge && apt-get -y autoclean" ;;
  dnf) cmd="dnf -y upgrade" ;;
  apk) cmd="apk update && apk upgrade --available" ;;
  pacman) cmd="pacman -Syu --noconfirm" ;;
  zypper) cmd="zypper -n refresh && zypper -n update" ;;
  *) per_ct_log "$ctid" "Gestionnaire inconnu → ignoré" ;;
esac
if [[ -n "$cmd" ]]; then
  if [[ "${DRY_RUN}" == "yes" ]]; then per_ct_log "$ctid" "[dry-run] pct exec $ctid -- sh -lc '$cmd'"
  else
    per_ct_log "$ctid" "Mise à jour…"
    if [[ "${VERBOSE}" == "yes" ]]; then pct exec "$ctid" -- sh -lc "$cmd" 2>&1 | tee -a "$LOG_DIR/${ctid}.log"; else pct exec "$ctid" -- sh -lc "$cmd" >> "$LOG_DIR/${ctid}.log" 2>&1; fi
    per_ct_log "$ctid" "OK"
  fi
fi
if [[ "$was_stopped" == "yes" ]]; then
  per_ct_log "$ctid" "Arrêt CT $ctid"
  if [[ "${DRY_RUN}" == "yes" ]]; then per_ct_log "$ctid" "[dry-run] pct stop $ctid"; else pct stop "$ctid"; fi
fi; }
run_updates(){ ensure_dirs; load_config; log "===== DÉBUT (dry-run=${DRY_RUN}) ====="
local cts processed=0 skipped=0; mapfile -t cts < <(list_cts)
if [[ ${#cts[@]} -eq 0 ]]; then log "Aucun CT"; exit 0; fi
for ct in "${cts[@]}"; do
  if should_process_ct "$ct"; then per_ct_log "$ct" "-------- CT $ct --------"; update_ct "$ct" || { per_ct_log "$ct" "Erreur"; }; ((processed++)) || true
  else ((skipped++)) || true; fi
done
log "===== FIN | traités=${processed}, ignorés=${skipped} ====="; }
reconfigure(){ load_config >/dev/null 2>&1 || true; assistant_config; }
do_install(){ ensure_dirs; if [[ -f "$CONFIG_FILE" ]]; then source "$CONFIG_FILE"; install_cron; else assistant_config; fi; log "Installation terminée"; }
show_help(){ cat <<EOF
$SCRIPT_NAME
Usage:
  $SCRIPT_NAME                 Lance l’update (ou assistant au 1er lancement)
  $SCRIPT_NAME --install       Installe/actualise cron à partir de la config
  $SCRIPT_NAME --configure     Reconfigure via assistant
  $SCRIPT_NAME --list          Liste les CT
  $SCRIPT_NAME --dry-run       Mise à jour simulée
  $SCRIPT_NAME --run-scheduled Appel par cron
  $SCRIPT_NAME --help          Aide
EOF
}
require_root
require_pve
ensure_dirs
OVERRIDE_DRYRUN=""
case "${1:-}" in
  --help|-h) show_help; exit 0 ;;
  --configure) reconfigure; exit 0 ;;
  --list) list_cts; exit 0 ;;
  --run-scheduled) run_updates; exit 0 ;;
  --dry-run) OVERRIDE_DRYRUN="yes"; shift || true ;;
  --install) do_install; exit 0 ;;
  "") : ;;
  *) echo "Option inconnue: $1"; show_help; exit 1 ;;
esac
if [[ -n "$OVERRIDE_DRYRUN" ]]; then load_config; DRY_RUN="$OVERRIDE_DRYRUN"; run_updates; else run_updates; fi
