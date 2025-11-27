EXTENDS Naturals


CONSTANTS BatteryMax, ChargeRate, DischargeRate,
                    MaxBrightness, SleepTimeout, ThermalMax, FanMax,
                    IdleDrain, DisplayDrain, SuspendDrain

VARIABLES power, battery, lid, charger,
                    display, brightness, wifi, bluetooth,
                    cpuMode, temperature, fan, sleepTimer

PowerStates == {"off", "on", "suspend"}
LidStates == {"open", "closed"}
DisplayStates == {"off", "on"}
CPUModes == {"performance", "balanced", "powersave"}

Init ==
    /\ power = "off"
    /\ battery \in 0..BatteryMax
    /\ lid = "closed"
    /\ charger = FALSE
    /\ display = "off"
    /\ brightness \in 0..MaxBrightness
    /\ wifi = FALSE
    /\ bluetooth = FALSE
    /\ cpuMode = "balanced"
    /\ temperature = 25
    /\ fan = 0
    /\ sleepTimer = 0

Plug ==
    /\ charger = FALSE
    /\ charger' = TRUE
    /\ UNCHANGED <<power, battery, lid, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

Unplug ==
    /\ charger = TRUE
    /\ charger' = FALSE
    /\ UNCHANGED <<power, battery, lid, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

SetBrightness(b) ==
    /\ b \in 0..MaxBrightness
    /\ display = "on"
    /\ brightness' = b
    /\ UNCHANGED <<power, battery, lid, charger, display, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

ToggleDisplay ==
    /\ display = "off" => display' = "on"
    /\ display = "on" => display' = "off"
    /\ UNCHANGED <<power, battery, lid, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

ToggleWifi ==
    /\ wifi' = ~wifi
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, bluetooth, cpuMode, temperature, fan, sleepTimer>>

ToggleBluetooth ==
    /\ bluetooth' = ~bluetooth
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, cpuMode, temperature, fan, sleepTimer>>

SetCPUMode(mode) ==
    /\ mode \in CPUModes
    /\ cpuMode' = mode
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, bluetooth, temperature, fan, sleepTimer>>

AdjustFan(speed) ==
    /\ speed \in 0..FanMax
    /\ fan' = speed
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, sleepTimer>>

ThermalTick ==
    /\ IF cpuMode = "performance" THEN tempRise = 3
         ELSE IF cpuMode = "balanced" THEN tempRise = 2
         ELSE tempRise = 1
    /\ temperature' = IF temperature + tempRise - fan <= ThermalMax
                                        THEN temperature + tempRise - fan
                                        ELSE ThermalMax
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, fan, sleepTimer>>

TickBatteryAndTimer ==
    /\ sleepTimer' = IF power = "on" /\\ display = "off" /\ sleepTimer < SleepTimeout
                                     THEN sleepTimer + 1
                                     ELSE IF power = "on" /\ display = "on" THEN 0 ELSE sleepTimer
    /\ IF charger = TRUE
             THEN battery' = IF battery + ChargeRate > BatteryMax THEN BatteryMax ELSE battery + ChargeRate
             ELSE IF power = "on"
                        THEN battery' = IF display = "on" THEN
                                                                IF battery >= DisplayDrain THEN battery - DisplayDrain ELSE 0
                                                                ELSE IF battery >= IdleDrain THEN battery - IdleDrain ELSE 0
                        ELSE battery' = IF battery >= SuspendDrain THEN battery - SuspendDrain ELSE 0
    /\ UNCHANGED <<power, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan>>

AutoSuspend ==
    /\ sleepTimer > SleepTimeout
    /\ power = "on"
    /\ power' = "suspend"
    /\ UNCHANGED <<battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

PressPower ==
    \/ ( /\ power = "off"
                /\ power' = "on"
                /\ display' = "on"
                /\ UNCHANGED <<battery, lid, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>> )
    \/ ( /\ power = "on"
                /\ power' = "off"
                /\ display' = "off"
                /\ UNCHANGED <<battery, lid, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>> )
    \/ ( /\ power = "suspend"
                /\ power' = "on"
                /\ display' = "on"
                /\ UNCHANGED <<battery, lid, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>> )

CloseLid ==
    /\ lid = "open"
    /\ lid' = "closed"
    /\ IF power = "on" THEN power' = "suspend" ELSE power' = power
    /\ display' = "off"
    /\ UNCHANGED <<battery, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

OpenLid ==
    /\ lid = "closed"
    /\ lid' = "open"
    /\ IF power = "suspend" THEN power' = "on" ELSE power' = power
    /\ IF power = "suspend" THEN display' = "on" ELSE display' = display
    /\ UNCHANGED <<battery, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

Next ==
    \/ Plug
    \/ Unplug
    \/ TickBatteryAndTimer
    \/ ThermalTick
    \/ AutoSuspend
    \/ PressPower
    \/ CloseLid
    \/ OpenLid
    \/ \E b \in 0..MaxBrightness: SetBrightness(b)
    \/ ToggleDisplay
    \/ ToggleWifi
    \/ ToggleBluetooth
    \/ \E m \in CPUModes: SetCPUMode(m)
    \/ \E s \in 0..FanMax: AdjustFan(s)

Spec == Init /\ [][Next]_<<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

BatteryRange == battery \in 0..BatteryMax
TempRange == temperature <= ThermalMax
FanRange == fan \in 0..FanMax
ZeroBatteryTurnsOff == battery = 0 => power = "off"

THEOREM Spec => []BatteryRange
THEOREM Spec => []TempRange

PROPERTY == <> (power = "on" /\ lid = "open" /\ display = "on")

\* Notes:
\* - This is an extended laptop model including display, brightness, wifi, bluetooth,
\*   CPU modes, thermal and fan behavior, and an auto-suspend timer.
\* - Charging and discharging drains are parametrized by constants in `laptop.cfg`.
\* - Adjust or extend constants in `laptop.cfg` for different scenarios.
