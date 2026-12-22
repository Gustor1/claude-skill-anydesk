#!/usr/bin/env bash
# AnyDesk helper for the /anydesk Claude Code skill (macOS and Linux).
# Usage: bash anydesk.sh [on|off|status|new-password]
# Prints KEY=value lines: ID, STATUS, PASSWORD, UNATTENDED, NOTE, ERROR.

ACTION="$(printf '%s' "${1:-on}" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
[ -z "$ACTION" ] && ACTION=on
case "$ACTION" in
  on|off|status|new-password) ;;
  *) echo "ERROR=bad_action ($ACTION). Use on, off, status or new-password."; exit 2 ;;
esac

OS="$(uname -s)"

find_anydesk() {
  if [ -n "$ANYDESK_PATH" ] && [ -x "$ANYDESK_PATH" ]; then echo "$ANYDESK_PATH"; return; fi
  if [ "$OS" = "Darwin" ]; then
    for p in "/Applications/AnyDesk.app/Contents/MacOS/AnyDesk" \
             "$HOME/Applications/AnyDesk.app/Contents/MacOS/AnyDesk"; do
      [ -x "$p" ] && { echo "$p"; return; }
    done
  fi
  command -v anydesk 2>/dev/null && return
  for p in /usr/bin/anydesk /usr/local/bin/anydesk /opt/anydesk/anydesk; do
    [ -x "$p" ] && { echo "$p"; return; }
  done
}

EXE="$(find_anydesk)"
if [ -z "$EXE" ]; then
  echo "ERROR=not_found"
  echo "NOTE=AnyDesk introuvable. Installe-le ou definis ANYDESK_PATH."
  exit 1
fi
echo "NOTE=AnyDesk: $EXE"

# macOS has no `timeout` by default: use it only when present.
if command -v timeout >/dev/null 2>&1; then
  ad() { timeout 20 "$EXE" "$@" 2>/dev/null; }
else
  ad() { "$EXE" "$@" 2>/dev/null; }
fi

is_running() { pgrep -i -x 'anydesk' >/dev/null 2>&1; }

get_id() { ad --get-id | grep -Eo '[0-9]{6,12}|[^[:space:]]+@ad' | head -n1; }

rand_pw() { LC_ALL=C tr -dc 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789' </dev/urandom | head -c 14; }

# Setting the password needs root. Only use sudo if it works without a prompt
# (nobody is at the keyboard to type a password).
can_root() { [ "$(id -u)" = "0" ] || sudo -n true 2>/dev/null; }

set_pw() {
  local pw="$1" pre=""
  [ "$(id -u)" = "0" ] || pre="sudo -n"
  # AnyDesk 7+ wants a permission profile; older versions take no argument.
  echo "$pw" | $pre "$EXE" --set-password _full_access >/dev/null 2>&1 && return 0
  echo "$pw" | $pre "$EXE" --set-password >/dev/null 2>&1
}

if [ "$ACTION" = "off" ]; then
  if can_root; then
    set_pw "$(rand_pw)" && echo "NOTE=Mot de passe change: l'ancien ne fonctionne plus."
  else
    echo "NOTE=Pas root/sudo sans mot de passe: mot de passe non change."
  fi
  if [ "$OS" = "Darwin" ]; then
    osascript -e 'quit app "AnyDesk"' >/dev/null 2>&1
  fi
  pkill -i -x 'anydesk' >/dev/null 2>&1
  sleep 2
  if is_running; then
    echo "STATUS=still_running"
    echo "NOTE=Le service AnyDesk tourne encore; il faut root pour l'arreter."
  else
    echo "STATUS=stopped"
  fi
  exit 0
fi

if [ "$ACTION" != "status" ] && ! is_running; then
  if [ "$OS" = "Darwin" ]; then
    open -a AnyDesk >/dev/null 2>&1 || nohup "$EXE" >/dev/null 2>&1 &
  else
    # Linux: the GUI needs the desktop session's display.
    export DISPLAY="${DISPLAY:-:0}"
    nohup "$EXE" >/dev/null 2>&1 &
  fi
  echo "NOTE=AnyDesk demarre."
fi

ID=""; STATUS=""
for _ in $(seq 1 15); do
  ID="$(get_id)"
  STATUS="$(ad --get-status | tr '[:upper:]' '[:lower:]' | tr -d '\r')"
  if [ -n "$ID" ] && printf '%s' "$STATUS" | grep -q online; then break; fi
  [ "$ACTION" = "status" ] && break
  sleep 3
done

if [ -n "$ID" ]; then echo "ID=$ID"; else echo "ERROR=no_id"; fi
if printf '%s' "$STATUS" | grep -q online; then echo "STATUS=online"
elif [ -n "$STATUS" ]; then echo "STATUS=$(printf '%s' "$STATUS" | head -n1)"
else echo "STATUS=unknown"; fi

if [ "$ACTION" = "new-password" ]; then
  if can_root; then
    PW="$(rand_pw)"
    if set_pw "$PW"; then
      echo "PASSWORD=$PW"; echo "UNATTENDED=yes"
    else
      echo "PASSWORD=unchanged"; echo "ERROR=set_password_failed"
    fi
  else
    echo "PASSWORD=unchanged"; echo "ERROR=not_admin"
    echo "NOTE=Il faut root, ou sudo sans mot de passe pour anydesk, pour changer le mot de passe a distance."
  fi
else
  echo "PASSWORD=unchanged"; echo "UNATTENDED=unknown"
fi
exit 0
