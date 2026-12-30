-- The rings: health, armor, needs, stress, voice, weapon, oxygen, developer mode.
local ZexM = ZexM
local UNARMED = Hud.Hash(`WEAPON_UNARMED`)

local hiddenWeapons = Hud.HashSet(Config.WhitelistedWeaponArmed)
local isDev = false
local radioActive = false
local oxygen

-- Sent by /dev and by the menu of the admins.
RegisterNetEvent('ascend-admin:client:ToggleDevmode', function()
    isDev = not isDev
end)

AddEventHandler('pma-voice:radioActive', function(active)
    radioActive = active == true
end)

-- ZexM can't read the breath of the player: a script can send it, from 0 to 100. nil hides the ring.
RegisterNetEvent('hud:client:UpdateOxygen', function(level)
    oxygen = tonumber(level)
end)

---@return integer weapon 0 without a weapon in hand
function Hud.GetWeapon(ped)
    local weapon = Hud.Hash(GetSelectedPedWeapon(ped))

    return weapon == UNARMED and 0 or weapon
end

local function isDead(ped)
    return IsEntityDead(ped) or Hud.Meta('isdead') == true or Hud.Meta('inlaststand') == true
end

---@return number percent
local function getHealth(ped)
    local max = tonumber(GetEntityMaxHealth(ped)) or 200
    if max <= 0 then max = 200 end

    return math.ceil(Hud.Clamp((GetEntityHealth(ped) or 0) / max * 100, 0, 100))
end

---@return table? voice nil while the voice of the server is off (6m_voix 0)
local function getVoice()
    local voice = ZexM.GetVoiceState and ZexM.GetVoiceState()
    if not voice or voice == 'off' then return end

    local state = LocalPlayer.state
    local proximity = state.proximity
    local range = type(proximity) == 'table' and proximity.index or proximity

    return {
        range = math.floor(Hud.Clamp(range or 2, 1, 3)),
        talking = MumbleIsPlayerTalking(PlayerId()) == true,
        radio = (tonumber(state.radioChannel) or 0) ~= 0,
        radioActive = radioActive
    }
end

---@return number percent
local function getNeed(name, default)
    return math.ceil(Hud.Clamp(Hud.Meta(name) or default, 0, 100))
end

CreateThread(function()
    while true do
        if Hud.visible then
            local ped = PlayerPedId()
            local weapon = Hud.GetWeapon(ped)

            Hud.Send('status', {
                dead = isDead(ped),
                health = getHealth(ped),
                armor = math.floor(Hud.Clamp(GetPedArmour(ped), 0, 100)),
                hunger = getNeed('hunger', 100),
                thirst = getNeed('thirst', 100),
                stress = Config.DisableStress and 0 or getNeed('stress', 0),
                armed = weapon ~= 0 and not hiddenWeapons[weapon],
                oxygen = oxygen and math.floor(Hud.Clamp(oxygen, 0, 100)) or nil,
                voice = getVoice(),
                dev = isDev
            })
        end

        Wait(250)
    end
end)
