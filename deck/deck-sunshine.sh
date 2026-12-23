#!/bin/bash
# Keeps Sunshine running in Desktop Mode. If it was opened by hand, waits until it is closed.
while pgrep -x sunshine >/dev/null; do sleep 5; done
exec flatpak run dev.lizardbyte.app.Sunshine
