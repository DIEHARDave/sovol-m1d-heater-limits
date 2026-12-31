# Sovol M1D heater limits fix

> **More for your M1D:** this fix is one of the plugins in HydraKit. See the [other M1D add-ons and plugins](https://projects.die-hard.net/hydrakit).

The Sovol M1D firmware turns off Klipper's temperature range check for the bed and all seven nozzles. If a temperature sensor fails, or a heater goes over its maximum temperature, the printer can keep running. This patch turns the check back on.

This is not a Sovol product. It changes safety code in your printer's firmware, so use it at your own risk.

**Affected firmware:** 1.8.4 and 1.8.6. Both have the same two files. Other versions have not been checked, and the installer stops if your files are different.

## What is tested

The faults were created on an emulated M1D that runs Sovol's Klipper files. The limits are 315 °C for the nozzles and 110 °C for the bed.

| Fault | Sovol's firmware | With this fix |
|---|---|---|
| Bed sensor unplugged, cold | Keeps running, shows -82 °C | Stops in 1 s |
| T0 sensor unplugged, cold | Keeps running, shows -105 °C | Stops in 1 s |
| Nozzle 3 sensor unplugged, cold | Keeps running, shows -115 °C | Stops in 1 s |
| Nozzle 3 sensor shorted, cold | Keeps running, shows 3758 °C | Stops in 2 s |
| Nozzle 3 sensor unplugged at 200 °C | Stops in 3 s | Stops in 1 s |
| Nozzle 3 heater stuck on | Still running at 318 °C | Stops just above 315 °C |
| Bed heater stuck on | Still running at 121 °C | Stops just above 110 °C |

Normal heating and a three-head print in the emulator had no false stops.

The fix is also installed on one real M1D. With its bed sensor unplugged and everything cold, Klipper stopped at startup with `MCU 'main_mcu' shutdown: ADC out of range` and named `heater_bed`. With the sensor plugged back in, it starts normally and all temperatures read correctly. That printer has since finished a 65-minute print that used three heads, with no false stops. **The other faults have not been tried on a real printer.**

## Install

You need SSH access to the printer, with `sudo`. The printer must be idle with all heaters off. The installer restarts Klipper.

```bash
git clone https://github.com/DIEHARDave/sovol-m1d-heater-limits.git
cd sovol-m1d-heater-limits
./install.sh
```

The installer checks your files, saves Sovol's originals in `/home/sovol/printer_data/before-heater-limits`, applies the patch and restarts Klipper. If Klipper does not become ready, it puts Sovol's files back.

A Sovol firmware update can overwrite the fix. Run `./install.sh` again after an update.

With [HydraKit](https://github.com/DIEHARDave/hydrakit), turn on `sovol-m1d-heater-limits` in `PLUGINS` instead. HydraKit runs the installer, and runs it again after a firmware update. If a new firmware has different files, the installer stops and the fix is off: `logs/hydrakit.log` says so.

## Undo

```bash
./uninstall.sh
```

This removes the fix, so the heater limits are off again.

## If the printer stops with "ADC out of range"

A sensor failed, or a heater went over its limit. Klipper names the sensor. Turn the printer off and check that sensor and its wiring before you use the printer again.

If Klipper hangs on a restart after such a stop, turn the printer off and on. This happened a few times in the emulator, and the cause is not known.

**The fix cannot cut power to a heater if its switch fails in the "on" position.** Klipper stops and reports the fault, but you must turn the printer off yourself.

## What was wrong

- Sovol's `klippy/extras/heaters.py` sets every heater's limits to -273.15 and 99999 at startup. The control boards get these limits when Klipper connects, so their range check can never stop the printer.
- The real limits are only restored when a turned-off nozzle is turned on again. Even then they do not reach the board, because `klippy/mcu.py` only sends limits when Klipper connects.

The patch changes both files:

- `heaters.py` sends the real limits at startup. Only a nozzle that is turned off gets wide limits, so you can still disconnect one without an error.
- `mcu.py` sends the new limits to the board when a nozzle is turned off or on while Klipper is running.

## Credits

rpcyan found the problem in Sovol's code. [Klipper](https://github.com/Klipper3d/klipper) is by Kevin O'Connor and contributors.

License: [GPL-3.0](LICENSE), the same as Klipper.
