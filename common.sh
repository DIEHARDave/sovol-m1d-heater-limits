# Shared by install.sh and uninstall.sh
KLIPPY=${KLIPPY:-/home/sovol/klipper/klippy}
BACKUP=${BACKUP:-/home/sovol/printer_data/before-heater-limits}
MOONRAKER=${MOONRAKER:-http://127.0.0.1:7125}
RESTART=${RESTART:-sudo systemctl restart klipper}
READY_WAIT=${READY_WAIT:-60}

SOVOL="f1a089ea200bdd46e6fc08b7b6eece46 a170d774449c08fbb847a0e24d2cdb31"
FIXED="a372ab86b540fcfb867e15e222014d75 a879d22f464384549d793c893882b154"

# Checksums of mcu.py and extras/heaters.py in a folder
sums() {
  echo "$(md5sum < "$1/mcu.py" | cut -c1-32) $(md5sum < "$1/extras/heaters.py" | cut -c1-32)"
}

# Copy both files over the ones in use, keeping their owner and mode
put() {
  cat "$1/mcu.py" > "$KLIPPY/mcu.py" && cat "$1/extras/heaters.py" > "$KLIPPY/extras/heaters.py"
}

state() {
  curl -s -m5 "$MOONRAKER/printer/info" |
    python3 -c 'import json,sys;print(json.load(sys.stdin)["result"]["state"])' 2>/dev/null
}

# True when nothing is printing or paused and every heater is off
idle() {
  curl -s -m5 "$MOONRAKER/printer/objects/query?print_stats=state&extruder=target&heater_bed=target$(printf '&heater_generic%%20Nozzle_%d=target' 1 2 3 4 5 6)" |
    python3 -c '
import json, sys
s = json.load(sys.stdin)["result"]["status"]
busy = s.pop("print_stats")["state"] in ("printing", "paused")
sys.exit(busy or any(h.get("target", 0) > 0 for h in s.values()))' 2>/dev/null
}

# Klipper may still be starting, right after a boot or another installer
wait_answer() {
  for _ in $(seq "$READY_WAIT"); do
    case "$(state)" in ready | shutdown | error) return ;; esac
    sleep 1
  done
}

# Wait until Klipper is ready and still ready 8 seconds later
ready() {
  sleep 5
  for _ in $(seq "$READY_WAIT"); do
    if [ "$(state)" = ready ]; then
      sleep 8
      [ "$(state)" = ready ] && return 0
    fi
    sleep 1
  done
  return 1
}

stop() { echo "$1" >&2; exit 1; }
