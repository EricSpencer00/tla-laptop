---- MODULE laptop ----

EXTENDS Naturals

CONSTANTS BatteryMax, ChargeRate, DischargeRate,
                    MaxBrightness, SleepTimeout, ThermalMax, FanMax,
                    IdleDrain, DisplayDrain, SuspendDrain

VARIABLES power, battery, lid, charger,
                    display, brightness, wifi, bluetooth,
                    cpuMode, temperature, fan, sleepTimer
                     , phase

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
    /\ phase = "user"

InitSmall ==
    /\ power = "off"
    /\ battery = BatteryMax
    /\ lid = "closed"
    /\ charger = FALSE
    /\ display = "off"
    /\ brightness = MaxBrightness
    /\ wifi = FALSE
    /\ bluetooth = FALSE
    /\ cpuMode = "balanced"
    /\ temperature = 25
    /\ fan = 0
    /\ sleepTimer = 0
    /\ phase = "user"

Plug ==
    /\ charger = FALSE
    /\ charger' = TRUE
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

ToTickPhase ==
    /\ phase = "user"
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

Unplug ==
    /\ charger = TRUE
    /\ charger' = FALSE
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

IncreaseBrightness ==
    /\ display = "on"
    /\ brightness < MaxBrightness
    /\ brightness' = brightness + 1
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, charger, display, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

DecreaseBrightness ==
    /\ display = "on"
    /\ brightness > 0
    /\ brightness' = brightness - 1
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, charger, display, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

ToggleDisplay ==
    /\ display = "off" => display' = "on"
    /\ display = "on" => display' = "off"
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

ToggleWifi ==
    /\ wifi' = ~wifi
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, bluetooth, cpuMode, temperature, fan, sleepTimer>>

ToggleBluetooth ==
    /\ bluetooth' = ~bluetooth
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, cpuMode, temperature, fan, sleepTimer>>

CycleCPUMode ==
    LET nextMode == CASE cpuMode = "performance" -> "balanced"
                    [] cpuMode = "balanced" -> "powersave"
                    [] cpuMode = "powersave" -> "performance"
     IN /\ cpuMode' = nextMode
         /\ phase' = "tick"
         /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, bluetooth, temperature, fan, sleepTimer>>

AdjustFan(speed) ==
    /\ speed \in 0..FanMax
    /\ fan' = speed
    /\ phase' = "tick"
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, sleepTimer>>

ThermalTick ==
    LET tempRise == IF cpuMode = "performance" THEN 3
                    ELSE IF cpuMode = "balanced" THEN 2
                    ELSE 1
     IN /\ temperature' = IF temperature + tempRise - fan <= ThermalMax
                        THEN temperature + tempRise - fan
                        ELSE ThermalMax
         /\ phase' = "user"
         /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, fan, sleepTimer>>

TickBatteryAndTimer ==
    /\ sleepTimer' = IF power = "on" /\ display = "off" /\ sleepTimer < SleepTimeout
                                     THEN sleepTimer + 1
                                     ELSE IF power = "on" /\ display = "on" THEN 0 ELSE sleepTimer
    /\ IF charger = TRUE
             THEN battery' = IF battery + ChargeRate > BatteryMax THEN BatteryMax ELSE battery + ChargeRate
            ELSE IF power = "on"
                       THEN battery' = IF display = "on" THEN
                                                IF battery >= DisplayDrain THEN battery - DisplayDrain ELSE 0
                                                ELSE IF battery >= IdleDrain THEN battery - IdleDrain ELSE 0
                        ELSE battery' = IF battery >= SuspendDrain THEN battery - SuspendDrain ELSE 0
    /\ phase' = "user"
    /\ UNCHANGED <<power, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan>>

AutoSuspend ==
    /\ sleepTimer > SleepTimeout
    /\ power = "on"
    /\ power' = "suspend"
    /\ phase' = "user"
    /\ UNCHANGED <<battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

ToUserPhase ==
    /\ phase = "tick"
    /\ phase' = "user"
    /\ UNCHANGED <<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

PressPower ==
    \/ ( /\ power = "off"
                /\ power' = "on"
                /\ display' = "on"
                /\ phase' = "tick"
                /\ UNCHANGED <<battery, lid, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>> )
    \/ ( /\ power = "on"
                /\ power' = "off"
                /\ display' = "off"
                /\ phase' = "tick"
                /\ UNCHANGED <<battery, lid, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>> )
    \/ ( /\ power = "suspend"
                /\ power' = "on"
                /\ display' = "on"
                /\ phase' = "tick"
                /\ UNCHANGED <<battery, lid, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>> )

CloseLid ==
    /\ lid = "open"
    /\ lid' = "closed"
    /\ IF power = "on" THEN power' = "suspend" ELSE power' = power
    /\ display' = "off"
    /\ phase' = "tick"
    /\ UNCHANGED <<battery, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

OpenLid ==
    /\ lid = "closed"
    /\ lid' = "open"
    /\ IF power = "suspend" THEN power' = "on" ELSE power' = power
    /\ IF power = "suspend" THEN display' = "on" ELSE display' = display
    /\ phase' = "tick"
    /\ UNCHANGED <<battery, charger, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>

Next ==
    \/ (phase = "user" /\ (Plug \/ Unplug \/ PressPower \/ CloseLid \/ OpenLid \/ IncreaseBrightness \/ DecreaseBrightness \/ ToggleDisplay \/ ToggleWifi \/ ToggleBluetooth \/ CycleCPUMode \/ (\E s \in 0..FanMax: AdjustFan(s))))
    \/ (phase = "user" /\ ToTickPhase)
    \/ (phase = "tick" /\ (TickBatteryAndTimer \/ ThermalTick \/ AutoSuspend \/ ToUserPhase))

Spec == Init /\ [][Next]_<<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer>>
SpecSmall == InitSmall /\ [][Next]_<<power, battery, lid, charger, display, brightness, wifi, bluetooth, cpuMode, temperature, fan, sleepTimer, phase>>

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

====
