-- What the other files share: is the HUD on the screen, the data of the player, and the link to the page.
Hud = {
    visible = false,
    cinematic = false,
    player = {} -- the player data of ascend-base
}

local ZexM = ZexM
local CORE = 'ascend-base'

local pageReady = false
local sent = {}

---@param value any
---@param min number
---@param max number
---@return number
function Hud.Clamp(value, min, max)
    return math.min(max, math.max(min, tonumber(value) or 0))
end

---ZexM may give a hash with or without its sign.
---@param hash any
---@return integer
function Hud.Hash(hash)
    return (math.tointeger(tonumber(hash)) or 0) & 0xFFFFFFFF
end

---@param set table<integer, boolean> a table of config.lua
---@return table<integer, boolean>
function Hud.HashSet(set)
    local result = {}

    for hash, value in pairs(set) do
        result[Hud.Hash(hash)] = value
    end

    return result
end

---@param key string a text of locales/, without "notify."
---@param kind? string
function Hud.Notify(key, kind)
    TriggerEvent('Ascend:Notify', Lang:t('notify.' .. key), kind or 'primary', 4000)
end

-- The page -----------------------------------------------------------------------------------------

---Tells the page how something is now, only when it changed.
---@param action string
---@param data any
function Hud.Send(action, data)
    if not pageReady then return end

    local message = json.encode(data)
    if sent[action] == message then return end

    sent[action] = message
    SendNUIMessage({ action = action, data = data })
end

---Tells the page that something happens, each time.
---@param action string
---@param data any
function Hud.Do(action, data)
    if pageReady then SendNUIMessage({ action = action, data = data }) end
end

---@return boolean
function Hud.IsPageReady()
    return pageReady
end

---The page has just loaded: it knows nothing yet.
function Hud.PageReady()
    pageReady = true
    sent = {}
end

-- On the screen ------------------------------------------------------------------------------------

local function isVisible()
    local state = LocalPlayer.state

    if state.isLoggedIn ~= true or state.invOpen == true then return false end
    if Hud.cinematic or IsHudHidden() or IsPauseMenuActive() then return false end

    return not (ZexM.IsLoadingScreenShown and ZexM.IsLoadingScreenShown())
end

CreateThread(function()
    if GetResourceState(CORE) ~= 'started' then
        print(('^3%s: %s is not started. Put its line before this one in server.cfg.^7'):format(GetCurrentResourceName(), CORE))
    end

    while true do
        Hud.visible = isVisible()
        Hud.Send('state', { visible = Hud.visible, cinematic = Hud.cinematic })

        Wait(150)
    end
end)

-- The player ---------------------------------------------------------------------------------------

---@param name string hunger, thirst, stress...
---@return any
function Hud.Meta(name)
    local metadata = Hud.player.metadata

    return type(metadata) == 'table' and metadata[name] or nil
end

local function setMeta(name, value)
    if type(Hud.player.metadata) ~= 'table' then Hud.player.metadata = {} end

    Hud.player.metadata[name] = value
end

RegisterNetEvent('Ascend:Client:OnPlayerUpdated', function(key, value)
    if key == 'all' then
        Hud.player = type(value) == 'table' and value or {}
    elseif key then
        Hud.player[key] = value
    end
end)

RegisterNetEvent('Ascend:Client:OnPlayerUnload', function()
    Hud.player = {}
end)

RegisterNetEvent('hud:client:UpdateNeeds', function(hunger, thirst)
    setMeta('hunger', hunger)
    setMeta('thirst', thirst)
end)

RegisterNetEvent('hud:client:UpdateStress', function(stress)
    setMeta('stress', stress)
end)

-- The HUD was restarted while the player is in the game.
CreateThread(function()
    if GetResourceState(CORE) ~= 'started' then return end

    local player = exports[CORE]:GetPlayerData()
    if player and player.metadata then Hud.player = player end
end)

-- Money --------------------------------------------------------------------------------------------

---@param kind string cash or bank
---@param change? number what was won, or lost when it is negative
local function showMoney(kind, amount, change)
    if kind ~= 'cash' and kind ~= 'bank' then return end

    Hud.Do('money', {
        type = kind,
        amount = math.floor(tonumber(amount) or 0),
        change = change and math.floor(change) or nil
    })
end

-- Sent by /cash and /bank.
RegisterNetEvent('hud:client:ShowAccounts', function(kind, amount)
    showMoney(kind, amount)
end)

RegisterNetEvent('hud:client:OnMoneyChange', function(kind, amount, isMinus)
    local money = Hud.player.money
    local change = tonumber(amount) or 0
    if not money or change == 0 then return end

    showMoney(kind, money[kind], isMinus and -change or change)
end)
