#!/bin/bash
# Installs deck-wire for the current user. No root needed. ./install.sh --remove uninstalls.
cd "$(dirname "$0")" || exit 1
BIN=~/.local/bin SHARE=~/.local/share/deck-wire UNITS=~/.config/systemd/user APPS=~/.local/share/applications

if [ "$1" = --remove ]; then
  systemctl --user disable --now deck-wire-watch.service 2>/dev/null
  nmcli con delete DeckWire 2>/dev/null
  nmcli con delete deck-wire-hotspot 2>/dev/null
  rm -f "$BIN/deck-wire" "$UNITS/deck-wire-watch.service" "$APPS"/deck-wire{,-wifi}.desktop ~/.local/state/deck-wire/hotspot-password \
    "$SHARE"/{gadget.sh,install-on-deck.sh,deck-sunshine.sh,deck-wire-sunshine.service}
  rmdir "$SHARE" 2>/dev/null
  systemctl --user daemon-reload
  echo "Removed from this PC. The key ~/.ssh/deck_wire and ~/.config/deck-wire are left."
  echo "On the Deck run:"
  echo "  systemctl --user disable --now deck-wire-sunshine.service"
  echo "  sudo bash ~/.local/share/deck-wire/install-on-deck.sh --remove"
  exit 0
fi

miss=
for c in nmcli ssh scp ssh-keygen ping pgrep; do command -v $c >/dev/null || miss="$miss $c"; done
[ -z "$miss" ] || { echo "Please install first:$miss"; exit 1; }
command -v moonlight >/dev/null || command -v moonlight-qt >/dev/null ||
  flatpak info com.moonlight_stream.Moonlight >/dev/null 2>&1 ||
  echo "Note: Moonlight is not installed, you need it before 'deck-wire setup'."

install -Dm755 deck-wire "$BIN/deck-wire"
mkdir -p "$SHARE" && install -m644 deck/* "$SHARE/"
install -Dm644 pc/deck-wire-watch.service "$UNITS/deck-wire-watch.service"
install -Dm644 pc/deck-wire.desktop "$APPS/deck-wire.desktop"
install -Dm644 pc/deck-wire-wifi.desktop "$APPS/deck-wire-wifi.desktop"
sed -i "s|^Exec=deck-wire|Exec=$BIN/deck-wire|" "$APPS"/deck-wire{,-wifi}.desktop
systemctl --user daemon-reload

echo "Installed. Next: plug the Deck in and run  deck-wire setup"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "Note: $BIN is not in PATH, use the full path: $BIN/deck-wire" ;; esac
