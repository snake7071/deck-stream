# deck-wire

Play Steam Deck games on your Linux PC's screen, with its mouse and keyboard, over a plain USB cable. No dock, no Ethernet adapter. Plug the Deck in and the stream opens by itself. There is also a [Wi-Fi mode](#wi-fi-mode) for playing while the Deck charges.

[По-русски](README.ru.md)

The Deck runs the game. Its USB-C port acts as a network card, so the PC gets a direct private link to it. [Sunshine](https://github.com/LizardByte/Sunshine) on the Deck sends the picture, [Moonlight](https://github.com/moonlight-stream/moonlight-qt) on the PC shows it and sends back your input.

Measured on a Steam Deck LCD and an Intel Iris Xe laptop, 1280x800 at 60 fps, USB 2.0 speed, a test 3D scene in Desktop Mode:

| | |
|---|---|
| Ping over the cable | about 2 ms |
| Lost in the network | 0% |
| Distinct frames on the PC screen | 59.8 per second |
| Capture and encoding on the Deck | 4.9 ms on average |
| Decoding and drawing on the PC | about 2.5 ms |
| Cable throughput | 356 Mbit/s (the stream uses up to 60) |

## What you need

- A Steam Deck with SteamOS. Tested on the LCD model with SteamOS 3.9; the OLED model is not tested.
- A Linux PC with NetworkManager, systemd, OpenSSH and Moonlight (`moonlight-qt` or the Flatpak).
- A USB cable that carries data, from a USB-A port of the PC to the Deck. A C-to-C cable may work but is not tested.

## Setup

**1. Deck BIOS.** Turn the Deck off, hold Volume Up and press Power. Go to Setup Utility > Advanced > USB Configuration > USB Dual-Role Device and choose **DRD**.

With DRD on, Windows on the Deck loses its USB ports, and some people report that booting from USB stops working. Switching back to XHCI undoes this.

**2. SSH on the Deck.** In Desktop Mode open Konsole:

```
passwd
sudo systemctl enable --now sshd
```

Skip `passwd` if you already have a password. SSH stays on after this, so choose a decent one.

**3. The PC.** Connect both to the same home network for the setup, plug the cable in and run:

```
git clone https://github.com/snake7071/deck-stream
cd deck-stream
./install.sh
deck-wire setup
deck-wire auto on
```

`setup` asks for the Deck password twice (login and sudo), installs Sunshine on the Deck if it is missing, checks the cable and pairs Moonlight. The first time, the Deck may ask to share its screen: allow it.

## Use

| Command | |
|---|---|
| `deck-wire` | play |
| `deck-wire wifi` / `wifi off` | play over Wi-Fi while the Deck charges / turn the hotspot off |
| `deck-wire auto on` / `off` | open the stream on every plug-in |
| `deck-wire status` | what is connected |
| `deck-wire test` | latency and speed of the link |
| `deck-wire ssh ...` | run a command on the Deck |

- `Ctrl+Alt+Shift+Q` closes the stream. It stays closed until you plug the Deck in again or run `deck-wire`.
- `Ctrl+Alt+Shift+M` switches the mouse mode if aiming feels wrong.
- Sunshine captures only Desktop Mode here. With `auto on`, a Deck in Gaming Mode is **switched to Desktop Mode when you plug it in**, unless a game is running. This also happens if you only wanted to charge it.
- A USB-A port gives little power (2.5 W on the laptop we measured), so the battery drains while you play. The Wi-Fi mode solves this.

## Wi-Fi mode

`deck-wire wifi` turns the PC into a 5 GHz hotspot, finds the Deck on it and opens the stream. The Deck's port stays free for the charger. Run `deck-wire setup` with the cable once before this.

1. Give the PC internet that does not use its Wi-Fi card: a network cable or USB tethering from a phone. Without it the stream works, but the PC and the Deck are offline.
2. Run `deck-wire wifi` in a terminal. The first time it creates the network `deck-wire` and prints its password.
3. Connect the Deck to that network. It remembers it, so later you only need step 2 or the launcher "Steam Deck over Wi-Fi".
4. `deck-wire wifi off` gives the PC its normal Wi-Fi back.

If the PC uses the **ufw** firewall, the Deck gets no address or internet until you allow it. Replace `wlan0` with your Wi-Fi card:

```
sudo ufw allow in on wlan0 to any port 67 proto udp
sudo ufw allow in on wlan0 to any port 53
sudo ufw route allow in on wlan0
```

These rules also apply when that card is on other networks, so remove them (`sudo ufw delete ...`) if you stop using the mode.

Measured on the same Deck and laptop (Intel AX201), next to each other, 1280x800 at 60 fps: ping about 3 ms, 0% lost, 598 Mbit/s, but about 52 distinct frames per second on the screen instead of about 60 with the cable. The cable is still smoother. The mode turns off Wi-Fi power saving on the Deck, because with it the ping jumped up to 200 ms; `wifi off` turns it back on.

## Settings

Create `~/.config/deck-wire/config` with the lines you want to change:

```
RES=1280x800
FPS=60
KBPS=60000
CODEC=H.264       # or HEVC, AV1, auto
DECODER=hardware  # or software, auto
APP=Desktop
WIFI_CHANNEL=149  # Wi-Fi mode; tries 149, 36 and 44 if not set
UI=en             # or ru
```

H.264 is the default because HEVC from the Deck gave a black screen on Intel Iris Xe.

## If it does not work

- **`status` shows no Deck on USB:** the cable may be for charging only, or DRD is off. On the Deck, `journalctl -u deck-wire` shows the reason.
- **Sunshine does not answer:** the Deck must be in Desktop Mode. Look at `systemctl --user status deck-wire-sunshine` on the Deck.
- **The stream does not open on plug-in:** `journalctl --user -u deck-wire-watch` on the PC.
- **The picture is there, but the mouse and keyboard do nothing:** press `Ctrl+Alt+Shift+Z` once in the stream window, Moonlight has not captured them.
- **A game's picture is frozen:** its window may be minimized on the Deck. Click its icon in the Deck's taskbar.
- `setup` saves a report to `~/.local/state/deck-wire/diag.txt`. It contains local IP addresses, so look through it before posting it in an issue.

## What it changes

- **On the PC:** files in your home folder, an SSH key `~/.ssh/deck_wire` and a NetworkManager profile `DeckWire` (10.55.0.1). The Wi-Fi mode adds a profile `deck-wire-hotspot` and keeps its password in `~/.local/state/deck-wire/hotspot-password`.
- **On the Deck:** the system service `deck-wire` with `/etc/deck-wire/gadget.sh` (10.55.0.2), the user service `deck-wire-sunshine`, and that key in `authorized_keys`. The files are listed in `/etc/atomic-update.conf.d` so that SteamOS updates keep them.

`./install.sh --remove` uninstalls the PC part and prints the commands for the Deck.

## Thanks

[DeckMTP](https://github.com/dafta/DeckMTP) showed that the Deck's port can work in device mode.

MIT license.
