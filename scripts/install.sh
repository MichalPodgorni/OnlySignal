#!/usr/bin/env bash
# Installs OnlySignal for the current user. No root needed.
set -euo pipefail
cd "$(dirname "$0")/.."

SIGNAL_CLI_VERSION=0.14.11
SIGNAL_CLI_SHA256=ec27e647a24fc308fa538bdedc5e47bb3029d4736993f3a067e5ffa3b834310a

bin="$HOME/.local/bin"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"

# Also when the source changed since, or an update would install the old program again.
if [[ ! -x onlysignal || -n "$(find cmd internal go.mod go.sum -newer onlysignal -print -quit 2>/dev/null)" ]]; then
  command -v go >/dev/null || { echo "Go is needed to build OnlySignal: https://go.dev/dl/" >&2; exit 1; }
  echo "Building OnlySignal..."
  make build
fi

mkdir -p "$bin" "$units" "$apps"
config="${XDG_CONFIG_HOME:-$HOME/.config}/onlysignal"
data="${XDG_DATA_HOME:-$HOME/.local/share}/onlysignal"

if ! command -v signal-cli >/dev/null && [[ ! -x "$bin/signal-cli" ]]; then
  if [[ "$(uname -sm)" != "Linux x86_64" ]]; then
    echo "Install signal-cli $SIGNAL_CLI_VERSION or newer first: https://github.com/AsamK/signal-cli" >&2
    exit 1
  fi
  echo "Downloading signal-cli $SIGNAL_CLI_VERSION (about 120 MB)..."
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  curl -fL --proto '=https' -o "$tmp/signal-cli.tar.gz" \
    "https://github.com/AsamK/signal-cli/releases/download/v$SIGNAL_CLI_VERSION/signal-cli-$SIGNAL_CLI_VERSION-Linux-native.tar.gz"
  echo "$SIGNAL_CLI_SHA256  $tmp/signal-cli.tar.gz" | sha256sum --check --quiet
  mkdir "$tmp/out"
  tar -xzf "$tmp/signal-cli.tar.gz" -C "$tmp/out" --no-same-owner
  found="$(find "$tmp/out" -type f -name signal-cli -print -quit)"
  [[ -n "$found" ]] || { echo "signal-cli was not in the download" >&2; exit 1; }
  install -m 755 "$found" "$bin/signal-cli"
fi

# Until January 2027 the program was called only-signal. Its settings and accounts move
# along, but only once it has stopped: two copies of the same accounts can unlink them.
if [[ -e "$units/only-signal.service" ]]; then
  systemctl --user disable --now only-signal.service
fi
for dir in "$config" "$data"; do
  old="${dir%/*}/only-signal"
  if [[ -d "$old" && ! -e "$dir" ]]; then mv "$old" "$dir"; fi
done
rm -f "$bin/only-signal" "$units/only-signal.service" "$apps/only-signal.desktop"

# The service may only write to these two, so they have to exist before it starts.
(umask 077 && mkdir -p "$config" "$data")
install -m 755 onlysignal "$bin/onlysignal"
sed "s|^ReadWritePaths=.*|ReadWritePaths=\"$data\" \"$config\"|" packaging/onlysignal.service > "$units/onlysignal.service"
chmod 644 "$units/onlysignal.service"
sed "s|^Exec=.*|Exec=\"$bin/onlysignal\" open|" packaging/onlysignal.desktop > "$apps/onlysignal.desktop"

command -v ffmpeg >/dev/null || echo "Tip: install ffmpeg, or voice messages will arrive as plain audio files."

systemctl --user daemon-reload
systemctl --user enable onlysignal.service
systemctl --user restart onlysignal.service

echo
echo "Installed and running. Open the control panel with:"
echo "  $bin/onlysignal open"
