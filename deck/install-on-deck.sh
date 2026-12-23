#!/bin/bash
# Run on the Deck by `deck-wire setup` through sudo. --remove takes everything back.
set -e
cd "$(dirname "$0")"
if [ "$1" = --remove ]; then
  systemctl disable --now deck-wire.service || true
  rm -f /etc/systemd/system/deck-wire.service /etc/atomic-update.conf.d/deck-wire.conf /etc/deck-wire/gadget.sh
  rmdir /etc/deck-wire 2>/dev/null || true
  systemctl daemon-reload
  echo "removed (Sunshine and SSH are left as they are)"
  exit 0
fi

flatpak info dev.lizardbyte.app.Sunshine >/dev/null 2>&1 || {
  echo "installing Sunshine from Flathub"
  flatpak install -y --noninteractive --system flathub dev.lizardbyte.app.Sunshine
}

install -Dm755 gadget.sh /etc/deck-wire/gadget.sh
cat > /etc/systemd/system/deck-wire.service <<'U'
[Unit]
Description=deck-wire: USB network to the PC
After=local-fs.target

[Service]
ExecStart=/bin/bash /etc/deck-wire/gadget.sh
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
U
# keep these files when SteamOS updates itself
mkdir -p /etc/atomic-update.conf.d
printf '%s\n' /etc/deck-wire/gadget.sh /etc/systemd/system/deck-wire.service \
  /etc/systemd/system/multi-user.target.wants/deck-wire.service > /etc/atomic-update.conf.d/deck-wire.conf
systemctl daemon-reload
systemctl enable deck-wire.service
systemctl restart deck-wire.service
if systemctl is-active -q firewalld; then
  firewall-cmd -q --permanent --zone=trusted --add-source=10.55.0.0/24 && firewall-cmd -q --reload
fi
sleep 5
{
  echo "== os"; grep -E '^(VERSION_ID|BUILD_ID|VARIANT_ID)' /etc/os-release; uname -r; cat /sys/class/dmi/id/product_name
  echo "== service"; systemctl --no-pager -l status deck-wire.service | tail -15
  echo "== usb"; lspci -nnk -d 1022:163a; ls -l /sys/class/udc
  echo "== net"; ip -br addr
  echo "== kernel"; dmesg | grep -iE 'dwc3|udc|gadget|extcon' | tail -20
  echo "== sunshine"; pgrep -a sunshine; ss -lntup | grep -E '479|480'
} > diag.txt 2>&1 || true
chown deck: diag.txt
echo "the Deck is set up"
