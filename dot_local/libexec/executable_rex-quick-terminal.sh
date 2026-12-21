#!/bin/bash
set -euo pipefail

rex="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
pid=$(/usr/bin/pgrep -u "$UID" -x Rex)
client=$("$rex" client list --json | /opt/homebrew/bin/jq -er --argjson pid "$pid" '
  [.clients[] | select(.info.kind == "app" and .connection_state == "connected"
    and .principal.transport == "unix" and .principal.pid == $pid)]
  | if length == 1 then .[0].client_id else error("No unique connected Rex app") end
')
exec "$rex" -C "$client" "do" client.quick_terminal.toggle
