-- The speedometer, and what is shown only in a vehicle: fuel, engine, nitro, seatbelt, harness, cruise, altitude.
local CORE = 'ascend-base'
local FACTOR = Config.UseMPH and 2.236936 or 3.6 -- from metres per second
local LOW_FUEL = 20
local FUEL_ALERT_EVERY = 60000

local showAltitude = false

-- What ZexM can't read, and other scripts tell. Forgotten when the player gets out: see README.md.
local told = {}

AddEventHandler('ascend-hud:vehicle', function(data)
    if type(data) ~= 'table' then return end

    for key, value in pairs(data) do
        told[key] = value
    end
end)

AddEventHandler('zex_fuel:onLevel', function(level)
    told.fuel = level
end)

RegisterNetEvent('hud:client:UpdateNitrous', function(level, isActive)
    told.nitro = tonumber(level)
    told.nitroActive = isActive == true
end)

RegisterNetEvent('hud:client:UpdateHarness', function(level)
    told.harnessLevel = tonumber(level)
end)

RegisterNetEvent('seatbelt:client:ToggleSeatbelt', function()
    told.seatbelt = not told.seatbelt
end)

RegisterNetEvent('seatbelt:client:ToggleCruise', function()
    told.cruise = not told.cruise
end)

RegisterNetEvent('hud:client:ToggleAirHud', function()
    showAltitude = not showAltitude
end)

-- The kind of vehicle ------------------------------------------------------------------------------

local categories

---@param vehicle number
---@return string? category the one of ascend-base/shared/vehicles.lua: helicopters, cycles...
function Hud.GetVehicleCategory(vehicle)
    if not categories then
        if GetResourceState(CORE) ~= 'started' then return end

        categories = {}

        for model, data in pairs(exports[CORE]:GetShared('Vehicles') or {}) do
            categories[Hud.Hash(joaat(model))] = data.category
        end
    end

    return categories[Hud.Hash(GetEntityModel(vehicle))]
end

-- What is known of the vehicle ---------------------------------------------------------------------

---@return number? fuel from 0 to 100, nil without a fuel script
local function getFuel(vehicle)
    local ok, level = pcall(function() return Entity(vehicle).state.fuel end)
    level = tonumber(ok and level or told.fuel)

    return level and math.floor(Hud.Clamp(level, 0, 100) + 0.5) or nil
end

---@return boolean? isOn nil without a seatbelt script
function Hud.GetSeatbelt()
    if told.seatbelt ~= nil then return told.seatbelt == true end

    return LocalPlayer.state.seatbelt
end

---@return number percent
local function getEngine(vehicle)
    local health = tonumber(GetVehicleEngineHealth(vehicle)) or 1000
    if health ~= health then health = 0 end -- not a number

    return math.floor(Hud.Clamp(health / 10, 0, 100))
end

local hasHarness = false

---@return number? percent nil without a harness in the inventory
local function getHarness()
    if not hasHarness then return end

    return math.floor(Hud.Clamp((told.harnessLevel or 20) * 5, 0, 100))
end

---@param vehicle number
---@return number speed in the unit of config.lua
function Hud.GetSpeed(vehicle)
    return (GetEntitySpeed(vehicle) or 0) * FACTOR
end

local function getAltitude(vehicle, category)
    if not showAltitude and category ~= 'helicopters' and category ~= 'planes' then return end

    return math.max(0, math.ceil(GetEntityCoords(vehicle).z))
end

-- The loops ----------------------------------------------------------------------------------------

---@return number? vehicle the one the player is in, but not a bicycle
local function getVehicle()
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false) or 0
    if vehicle == 0 or Hud.GetVehicleCategory(vehicle) == 'cycles' then return end

    return vehicle
end

CreateThread(function()
    local last

    while true do
        local vehicle = getVehicle()

        if vehicle ~= last then
            told, last = {}, vehicle
        end

        if not vehicle then
            Hud.Send('vehicle', false)
        elseif Hud.visible then
            local altitude = getAltitude(vehicle, Hud.GetVehicleCategory(vehicle))

            Hud.Send('vehicle', {
                speed = math.floor(Hud.GetSpeed(vehicle) + 0.5),
                engine = getEngine(vehicle),
                fuel = getFuel(vehicle),
                altitude = altitude,
                unbuckled = not altitude and Hud.GetSeatbelt() == false,
                nitro = tonumber(told.nitro),
                nitroActive = told.nitroActive == true,
                harness = getHarness(),
                cruise = told.cruise == true
            })
        end

        Wait(not vehicle and 400 or Hud.menu.smoothSpeedometer and 50 or 200)
    end
end)

CreateThread(function()
    while true do
        local vehicle = getVehicle()

        hasHarness = vehicle ~= nil
            and GetResourceState('ox_inventory') == 'started'
            and (tonumber(exports.ox_inventory:GetItemCount('harness')) or 0) > 0

        Wait(2000)
    end
end)

CreateThread(function()
    while true do
        local vehicle = Hud.visible and Hud.menu.lowFuelAlert and getVehicle()
        local fuel = vehicle and getFuel(vehicle)

        if fuel and fuel <= LOW_FUEL then
            Hud.Do('sound', 'fuel')
            Hud.Notify('low_fuel', 'error')
            Wait(FUEL_ALERT_EVERY)
        end

        Wait(5000)
    end
end)
