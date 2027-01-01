#!/usr/bin/env bash
# Removes the program. Your accounts and chats stay until you delete them yourself.
set -euo pipefail
systemctl --user disable --now onlysignal.service 2>/dev/null || true
rm -f "$HOME/.local/bin/onlysignal" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/onlysignal.service" \
  "${XDG_DATA_HOME:-$HOME/.local/share}/applications/onlysignal.desktop"
systemctl --user daemon-reload
echo "Removed. Still on disk:"
echo "  ${XDG_DATA_HOME:-$HOME/.local/share}/onlysignal   (accounts; disconnect them in the panel before deleting)"
echo "  ${XDG_CONFIG_HOME:-$HOME/.config}/onlysignal"
echo "  $HOME/.local/bin/signal-cli"
