#!/bin/bash
# deck-wire on the Steam Deck: turns the USB-C port into a network card (CDC-NCM).
# Runs as a service, waits for a PC on the cable and brings up 10.55.0.2.
G=/sys/kernel/config/usb_gadget/deckwire
HOST_MAC=02:de:c1:55:00:01      # what the PC sees
DECK_MAC=02:de:c1:55:00:02
IP=10.55.0.2/24

PCI=0000:04:00.3                # the dual-role controller, AMD 1022:163a
for d in /sys/bus/pci/devices/*; do
  [ "$(cat "$d/vendor" 2>/dev/null) $(cat "$d/device" 2>/dev/null)" = "0x1022 0x163a" ] && PCI=${d##*/}
done

driver() { basename "$(readlink -f /sys/bus/pci/devices/$PCI/driver 2>/dev/null)" 2>/dev/null; }

prepare() {
  modprobe -a dwc3-pci libcomposite usb_f_ncm || { echo "the kernel has no USB gadget modules"; return 1; }
  modprobe extcon-steamdeck 2>/dev/null
  if [ "$(driver)" = xhci_hcd ] && [ "$(cat /sys/bus/pci/devices/$PCI/device)" = 0x163a ]; then
    echo $PCI > /sys/bus/pci/drivers/xhci_hcd/unbind
    echo $PCI > /sys/bus/pci/drivers/dwc3-pci/bind
  fi
  [ "$(driver)" = dwc3-pci ] || { echo "the USB controller is not in DRD mode (driver: $(driver)), check the BIOS"; return 1; }
  mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config
  [ -d $G ] && return 0
  mkdir $G && cd $G || return 1
  echo 0x1d6b > idVendor; echo 0x0103 > idProduct; echo 0x0320 > bcdUSB
  mkdir -p strings/0x409 configs/c.1/strings/0x409 functions/ncm.usb0
  echo deckwire > strings/0x409/serialnumber
  echo deck-wire > strings/0x409/manufacturer
  echo "Steam Deck wire" > strings/0x409/product
  echo NCM > configs/c.1/strings/0x409/configuration
  echo 250 > configs/c.1/MaxPower
  echo $HOST_MAC > functions/ncm.usb0/host_addr
  echo $DECK_MAC > functions/ncm.usb0/dev_addr
  ln -s functions/ncm.usb0 configs/c.1/
  cd /
}

cleanup() {
  [ -d $G ] || exit 0
  echo > $G/UDC 2>/dev/null
  rm -f $G/configs/c.1/ncm.usb0
  rmdir $G/configs/c.1/strings/0x409 $G/configs/c.1 $G/functions/ncm.usb0 $G/strings/0x409 $G
  exit 0
}
trap cleanup TERM INT

prepare || exit 1
echo "ready, waiting for the cable"
last=
while :; do
  udc=$(ls /sys/class/udc 2>/dev/null | head -1)
  if [ -n "$udc" ]; then
    [ "$(cat $G/UDC)" = "$udc" ] || { echo "$udc" > $G/UDC && echo "port $udc enabled"; }
    IF=$(cat $G/functions/ncm.usb0/ifname 2>/dev/null)
    if [ -d "/sys/class/net/$IF" ]; then
      ip -4 addr show dev "$IF" | grep -q "${IP%/*}/" || ip addr add $IP dev "$IF"
      ip link show dev "$IF" | grep -q '[<,]UP[,>]' || ip link set "$IF" up
    fi
    st="$(cat "/sys/class/udc/$udc/state") $(cat "/sys/class/udc/$udc/current_speed")"
  else
    st="no UDC (the port is in host mode or empty)"
  fi
  [ "$st" = "$last" ] || { echo "state: $st"; last=$st; }
  sleep 2 & wait $!
done
