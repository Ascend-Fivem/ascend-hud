-- The menu, and the choices of the player. They are kept on their PC, for this server.
local KEY = 'ascend-hud:menu'
local CLOSE_DELAY = 300 -- the Escape that closes the menu must not open the one of the game

---What was saved, or what the page sends, with the choice of config.lua for all that is missing or wrong.
---@param input any
---@return table<string, boolean>
local function sanitize(input)
    if type(input) ~= 'table' then input = {} end

    local result = {}

    for name, default in pairs(Config.Menu) do
        local value = input[name]

        if type(value) ~= 'boolean' then value = default end
        result[name] = value
    end

    return result
end

local function load()
    local saved = GetResourceKvpString(KEY)
    if not saved or saved == '' then return sanitize() end

    local ok, data = pcall(json.decode, saved)

    return sanitize(ok and data)
end

Hud.menu = load()

---@param settings any
local function save(settings)
    Hud.menu = sanitize(settings)
    SetResourceKvp(KEY, json.encode(Hud.menu))
end

-- Cinematic mode -----------------------------------------------------------------------------------

---DisplayHud also hides the minimap, and the other scripts look at it to hide theirs.
---@param on boolean
local function setCinematic(on)
    if Hud.cinematic == on then return end

    Hud.cinematic = on
    DisplayHud(not on)

    if not Hud.menu.cinematicMessages then return end

    if on then
        Hud.Notify('cinematic_on')
    else
        Hud.Notify('cinematic_off', 'error')
    end
end

local function toggleCinematic()
    setCinematic(not Hud.cinematic)
end

RegisterCommand('cinematic', toggleCinematic, false)
RegisterNetEvent('hud:client:ToggleCinematic', toggleCinematic)

-- Open and close -----------------------------------------------------------------------------------

local isOpen = false

local function openMenu()
    if isOpen or not Hud.IsPageReady() or IsPauseMenuActive() then return end
    if LocalPlayer.state.isLoggedIn ~= true or LocalPlayer.state.invOpen == true then return end

    isOpen = true
    SetNuiFocus(true, true)
    Hud.Do('open', { settings = Hud.menu, cinematic = Hud.cinematic })

    CreateThread(function()
        local closedAt

        while true do
            if not isOpen then closedAt = closedAt or GetGameTimer() end
            if closedAt and GetGameTimer() - closedAt > CLOSE_DELAY then break end

            DisableControlAction(0, 199, true)
            DisableControlAction(0, 200, true)

            Wait(0)
        end
    end)
end

local function closeMenu()
    if not isOpen then return end

    isOpen = false
    SetNuiFocus(false, false)
    Hud.Do('close')
end

RegisterCommand('menu', openMenu, false)
RegisterKeyMapping('menu', 'HUD: open the menu', 'keyboard', Config.OpenMenu)

-- ZexM takes the mouse back when a menu of the game opens.
AddEventHandler('sixm:focusLost', function(resource)
    if resource == GetCurrentResourceName() then closeMenu() end
end)

AddEventHandler('onClientResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    if isOpen then SetNuiFocus(false, false) end
    if Hud.cinematic then DisplayHud(true) end
end)

-- Reset --------------------------------------------------------------------------------------------

---Loads the page again, for when it acts up.
local function restartHud()
    closeMenu()
    Hud.Notify('hud_restart', 'error')
    Hud.Do('restart')

    Wait(2000)
    Hud.Notify('hud_start', 'success')
end

RegisterCommand('resethud', restartHud, false)

-- The page -----------------------------------------------------------------------------------------

RegisterNUICallback('ready', function(_, answer)
    Hud.PageReady()

    answer({
        settings = Hud.menu,
        unit = Config.UseMPH and 'MPH' or 'KM/H',
        maxSpeed = tonumber(Config.MaxSpeed) or 160
    })
end)

RegisterNUICallback('close', function(_, answer)
    closeMenu()
    answer({})
end)

RegisterNUICallback('save', function(settings, answer)
    save(settings)
    answer({})
end)

RegisterNUICallback('reset', function(_, answer)
    save()
    Hud.Notify('hud_settings_loaded', 'success')
    answer(Hud.menu)
end)

RegisterNUICallback('restart', function(_, answer)
    answer({})
    restartHud()
end)

RegisterNUICallback('cinematic', function(data, answer)
    setCinematic(data and data.on == true)
    answer({})
end)
