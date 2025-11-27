## TLA+ Laptop Specification

A Formal Methods specification for a laptop.

Running the spec with TLC
-------------------------

To run the spec using the standalone TLC tool (replace `/path/to/tla2tools.jar` with your copy):

```bash
java -cp /path/to/tla2tools.jar tlc2.TLC -config laptop.cfg laptop.tla
```

Or open the files in the TLA+ Toolbox and run the model using `laptop.cfg`.

What is modeled
----------------
- Power states: `off`, `on`, `suspend`
- Battery level and charging/discharging behavior
- Lid open/closed and auto-suspend on lid close
- Display on/off and brightness (0..`MaxBrightness`)
- Wi‑Fi and Bluetooth toggles
- CPU mode (`performance`, `balanced`, `powersave`)
- Thermal state and fan speed with simple dynamics
- Auto-suspend timer when idle

Properties to check
-------------------
- `BatteryRange`: battery stays within `0..BatteryMax` (safety)
- `TempRange`: temperature stays <= `ThermalMax` (safety)
- `PROPERTY`: eventually the laptop is `on` with the lid open and display on (liveness)

If you run TLC and get a counterexample, paste it here and I can help interpret it.