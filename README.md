# ascend-hud

The HUD of Ascend, for ZexM (GTA VI): health, armor, hunger, thirst, stress, weapon, voice, speedometer, compass, money.
A ring shows only when it matters, unless the player asks for it always in the menu.

![menu](.github/images/hud-menu.png)

It needs `ascend-base`. In `server.cfg`, after it:

```
ensure ascend-hud
```

## Commands and keys

| | |
|---|---|
| **I** or `/menu` | The menu. The choices are kept on the player's PC |
| `/cash`, `/bank` | Shows the money |
| `/cinematic` | Hides everything and adds black bars. Again to go back |
| `/resethud` | Loads the HUD again, if it acts up |
| `/dev` | Developer mode, for admins |

The key, the unit of speed, the stress and what a new player starts with are in `config.lua`.

## What ZexM can't do yet

| | |
|---|---|
| Round minimap, moving it | A script can only show or hide the minimap. The HUD goes around it |
| Street names | Name your own places in `Config.Places` |
| Fuel, seatbelt, nitro, cruise | Hidden until a script tells them, see below |
| Stamina, breath, parachute | Not shown. A script can send the breath |

The voice ring needs `set 6m_voix 1` in `config.cfg`, and falling at 100 stress needs `set 6m_natives_joueur 1`.

## For your scripts

Client side:

```lua
-- Send again when a value changes. Forgotten when the player gets out of the vehicle.
TriggerEvent('ascend-hud:vehicle', { fuel = 80, seatbelt = true })

TriggerEvent('seatbelt:client:ToggleSeatbelt')
TriggerEvent('seatbelt:client:ToggleCruise')
TriggerEvent('hud:client:UpdateNitrous', level, isActive)
TriggerEvent('hud:client:UpdateHarness', usesLeft)      -- out of 20, needs the item "harness"
TriggerEvent('hud:client:UpdateOxygen', percent)        -- nil hides it
TriggerEvent('hud:client:ToggleAirHud')                 -- the altitude, always shown in planes and helicopters
TriggerServerEvent('hud:server:GainStress', amount)
TriggerServerEvent('hud:server:RelieveStress', amount)
```

The HUD also reads `Entity(vehicle).state.fuel` and `LocalPlayer.state.seatbelt`. Hunger, thirst and stress come from the
metadata of ascend-base: set them there, the HUD follows. It hides with the inventory, the pause menu, and when a script
calls `DisplayHud(false)`.
