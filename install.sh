#!/bin/bash
# Installs the heater limit fix on a Sovol M1D. Run it on the printer.
# Puts Sovol's files back by itself if Klipper does not become ready.
set -u
cd "$(dirname "$0")" || exit 1
. ./common.sh

now=$(sums "$KLIPPY")
[ "$now" = "$FIXED" ] && { echo "The fix is already installed."; exit 0; }
[ "$now" = "$SOVOL" ] || stop "Your mcu.py or heaters.py is not the version this fix was made for. Nothing was changed."

# Build the fixed files in a temporary folder and check them first
new=$(mktemp -d) || exit 1
trap 'rm -rf "$new"' EXIT
mkdir -p "$new/klippy/extras"
cp "$KLIPPY/mcu.py" "$new/klippy/" && cp "$KLIPPY/extras/heaters.py" "$new/klippy/extras/" || exit 1
patch=$PWD/heater-limits.patch
(cd "$new" && GIT_CEILING_DIRECTORIES=/ git apply "$patch") || stop "The patch did not apply. Nothing was changed."
[ "$(sums "$new/klippy")" = "$FIXED" ] || stop "The patched files are not as expected. Nothing was changed."

wait_answer
idle || stop "The printer is busy, a heater is on, or Klipper is not answering. Nothing was changed."

mkdir -p "$BACKUP/extras" && cp -p "$KLIPPY/mcu.py" "$BACKUP/" &&
  cp -p "$KLIPPY/extras/heaters.py" "$BACKUP/extras/" &&
  [ "$(sums "$BACKUP")" = "$SOVOL" ] || stop "Could not make a backup. Nothing was changed."

put "$new/klippy" && [ "$(sums "$KLIPPY")" = "$FIXED" ] || { put "$BACKUP"; stop "Could not write the files. Sovol's files are back."; }
idle || { put "$BACKUP"; stop "The printer became busy. Sovol's files are back and Klipper was not restarted."; }

echo "Restarting Klipper..."
$RESTART
if ready; then
  echo "Installed. Klipper is ready."
  echo "Sovol's files are saved in $BACKUP"
else
  echo "Klipper did not become ready. Putting Sovol's files back..." >&2
  put "$BACKUP"
  $RESTART
  ready && stop "Sovol's files are back and Klipper is ready."
  stop "Sovol's files are back, but Klipper is not ready (state: $(state)). Turn the printer off and on."
fi
