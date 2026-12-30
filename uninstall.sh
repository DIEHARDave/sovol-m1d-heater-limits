#!/bin/bash
# Puts Sovol's original files back on a Sovol M1D. Run it on the printer.
set -u
cd "$(dirname "$0")" || exit 1
. ./common.sh

now=$(sums "$KLIPPY")
[ "$now" = "$SOVOL" ] && { echo "Sovol's files are already in place."; exit 0; }
# A firmware update put other files there: nothing of this fix is left
if [ "${now% *}" != "${FIXED% *}" ] && [ "${now#* }" != "${FIXED#* }" ]; then
  echo "The fix is not installed. Nothing was changed."
  exit 0
fi
[ "$now" = "$FIXED" ] || stop "Your mcu.py or heaters.py was changed since the install. Nothing was changed."
[ "$(sums "$BACKUP")" = "$SOVOL" ] || stop "No good backup in $BACKUP. Nothing was changed."
wait_answer
idle || stop "The printer is busy, a heater is on, or Klipper is not answering. Nothing was changed."

put "$BACKUP" && [ "$(sums "$KLIPPY")" = "$SOVOL" ] || stop "Could not write the files. Copy them by hand from $BACKUP"
echo "Restarting Klipper..."
$RESTART
ready && echo "Sovol's files are back. Klipper is ready. The heater limits are off again." ||
  stop "Sovol's files are back, but Klipper is not ready (state: $(state)). Turn the printer off and on."
