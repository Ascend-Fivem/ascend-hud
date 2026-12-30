-- Gaining stress, and what it does to the screen.
if Config.DisableStress then return end

local SPEED_EVERY = 10000
local SHOT_EVERY = 1000
local SHAKE = 'HAND_SHAKE'

local calmWeapons = Hud.HashSet(Config.WhitelistedWeaponStress)
local calmVehicles = Hud.HashSet(Config.WhitelistedVehicles)

local function gainStress()
    TriggerServerEvent('hud:server:GainStress', math.random(1, 3))
end

-- Speeding -----------------------------------------------------------------------------------------

---@return boolean
local function isTooFast(vehicle)
    if calmVehicles[Hud.Hash(GetEntityModel(vehicle))] then return false end

    local category = Hud.GetVehicleCategory(vehicle)
    if category and Config.VehicleStress[category] == false then return false end

    local isUnbuckled = Hud.GetSeatbelt() == false and category ~= 'motorcycles'

    return Hud.GetSpeed(vehicle) >= (isUnbuckled and Config.MinimumSpeedUnbuckled or Config.MinimumSpeed)
end

CreateThread(function()
    while true do
        Wait(SPEED_EVERY)

        local vehicle = GetVehiclePedIsIn(PlayerPedId(), false) or 0
        if Hud.visible and vehicle ~= 0 and isTooFast(vehicle) then gainStress() end
    end
end)

-- Shooting -----------------------------------------------------------------------------------------

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local weapon = Hud.visible and Hud.GetWeapon(ped) or 0
        local wait = 1000

        if weapon ~= 0 and not calmWeapons[weapon] then
            wait = 0

            if IsPedShooting(ped) and math.random() < Config.StressChance then
                gainStress()
                wait = SHOT_EVERY
            end
        end

        Wait(wait)
    end
end)

-- The screen ---------------------------------------------------------------------------------------

---@param ranges table[] a table of config.lua, each with min and max
---@return table?
local function findRange(ranges, stress)
    for _, range in ipairs(ranges) do
        if stress >= range.min and stress <= range.max then return range end
    end
end

---The view shakes and its edges get dark.
---@param ms number
local function shake(ms)
    Hud.Do('stress', ms)
    ShakeGameplayCam(SHAKE, 1.5)
    Wait(ms)
    StopGameplayCamShaking(true)
end

---At 100: the player falls and blacks out a few times.
---@param ms number
local function faint(ms)
    local times = math.random(2, 4)

    shake(ms)

    if not IsPedInAnyVehicle(PlayerPedId(), false) then SetPedToRagdoll(PlayerPedId(), times * 1750) end

    for _ = 1, times do
        Wait(1750)
        Hud.Do('blackout', 1000)
    end
end

---@param stress number
---@return number ms between two effects
local function getInterval(stress)
    local range = findRange(Config.EffectInterval, stress)

    return range and range.timeout or 60000
end

CreateThread(function()
    local last = GetGameTimer()

    while true do
        Wait(1000)

        local stress = tonumber(Hud.Meta('stress')) or 0

        -- The interval is read again each time: it gets shorter as the stress goes up.
        if Hud.visible
            and stress >= Config.MinimumStress
            and GetGameTimer() - last >= getInterval(stress)
            and not IsEntityDead(PlayerPedId())
        then
            local range = findRange(Config.Intensity.blur, stress)
            local ms = range and range.intensity or 1500

            if stress >= 100 then faint(ms) else shake(ms) end

            last = GetGameTimer()
        end
    end
end)
