local CORE = 'ascend-base'
local Ascend = exports[CORE]:GetCoreObject({ 'Functions', 'Commands' })
local MINUTE = 60000

-- Commands -----------------------------------------------------------------------------------------

---@param kind string cash or bank
---@return fun(source: number)
local function showAccount(kind)
    return function(source)
        local player = source > 0 and exports[CORE]:GetPlayer(source)
        if not player then return end

        TriggerClientEvent('hud:client:ShowAccounts', source, kind, player.PlayerData.money[kind])
    end
end

Ascend.Commands.Add('cash', 'Check Cash Balance', {}, false, showAccount('cash'))
Ascend.Commands.Add('bank', 'Check Bank Balance', {}, false, showAccount('bank'))

Ascend.Commands.Add('dev', 'Enable/Disable developer Mode', {}, false, function(source)
    if source > 0 then TriggerClientEvent('ascend-admin:client:ToggleDevmode', source) end
end, 'admin')

-- Stress -------------------------------------------------------------------------------------------

---@param amount any sent by the player, never to be trusted
---@return number?
local function checkAmount(amount)
    if type(amount) ~= 'number' or amount ~= amount then return end

    amount = math.floor(amount)
    if amount < 1 or amount > 100 then return end

    return amount
end

---@param player table
---@param change number
---@return boolean hasChanged
local function changeStress(player, change)
    local before = tonumber(player.PlayerData.metadata.stress) or 0
    local after = math.min(100, math.max(0, before + change))
    if after == before then return false end

    player.Functions.SetMetaData('stress', after)

    return true
end

RegisterNetEvent('hud:server:GainStress', function(amount)
    if Config.DisableStress then return end

    local source = source
    local player = exports[CORE]:GetPlayer(source)
    amount = checkAmount(amount)
    if not player or not amount then return end

    local job = player.PlayerData.job
    if Config.WhitelistedJobs[job.type] or Config.WhitelistedJobs[job.name] then return end

    if changeStress(player, amount) then
        TriggerClientEvent('Ascend:Notify', source, Lang:t('notify.stress_gain'), 'error', 1500)
    end
end)

RegisterNetEvent('hud:server:RelieveStress', function(amount)
    if Config.DisableStress then return end

    local source = source
    local player = exports[CORE]:GetPlayer(source)
    amount = checkAmount(amount)
    if not player or not amount then return end

    if changeStress(player, -amount) then
        TriggerClientEvent('Ascend:Notify', source, Lang:t('notify.stress_removed'))
    end
end)

CreateThread(function()
    local relief = tonumber(Config.StressRelief) or 0
    if Config.DisableStress or relief <= 0 then return end

    while true do
        Wait(MINUTE)

        for _, id in ipairs(GetPlayers()) do
            local player = exports[CORE]:GetPlayer(tonumber(id))
            if player then changeStress(player, -relief) end
        end
    end
end)
