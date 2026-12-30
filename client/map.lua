-- The compass, the names next to it, and the minimap of the game.
-- A script can show or hide the minimap of GTA VI, but not move it or make it round: the HUD goes around it.
local ZexM = ZexM
local METRES_PER_MILE = 1609.344
local WAYPOINT = 8 -- the kind of blip
local HAIR = 0.3   -- the edges move by less than this when the map turns

local function isInVehicle()
    return (GetVehiclePedIsIn(PlayerPedId(), false) or 0) ~= 0
end

-- The minimap --------------------------------------------------------------------------------------
-- Its edges are in hundredths of the height of the screen, from the bottom left corner.

local edges

local function hasMoved(new)
    if not edges or edges.shown ~= new.shown then return true end

    for _, side in ipairs({ 'left', 'right', 'bottom', 'top' }) do
        if math.abs(new[side] - edges[side]) >= HAIR then return true end
    end

    return false
end

local function setEdges(shown, left, right, bottom, top)
    if not top then return end

    local new = { shown = shown == true, left = left, right = right, bottom = bottom, top = top }
    if hasMoved(new) then edges = new end
end

AddEventHandler('sixm:minimapChanged', setEdges)

---'player' leaves the choice of the settings of the game.
local function getMinimapMode()
    if not Hud.menu.minimap then return 'never' end
    if Hud.menu.minimapOnlyInVehicle and not isInVehicle() then return 'never' end

    return 'player'
end

CreateThread(function()
    local mode

    if ZexM.GetMinimapEdges then setEdges(ZexM.GetMinimapEdges()) end

    while true do
        local wanted = getMinimapMode()

        if wanted ~= mode then
            mode = wanted
            ZexM.SetMinimapMode(mode)
        end

        if edges then
            Hud.Send('map', {
                shown = edges.shown and mode ~= 'never',
                left = edges.left,
                right = edges.right,
                bottom = edges.bottom,
                top = edges.top
            })
        end

        Wait(250)
    end
end)

-- The compass --------------------------------------------------------------------------------------

---@return number heading 0 north, 90 east
local function getHeading()
    local angle = Hud.menu.compassFollowCam and GetGameplayCamRot(2).z or GetEntityHeading(PlayerPedId())

    return math.floor(-angle % 360.0 + 0.5) % 360
end

local function isCompassShown()
    return Hud.visible and Hud.menu.compass and (not Hud.menu.compassOnlyInVehicle or isInVehicle())
end

CreateThread(function()
    while true do
        local shown = isCompassShown()

        Hud.Send('compass', shown and { heading = getHeading() } or false)
        Wait(not shown and 300 or Hud.menu.smoothCompass and 16 or 75)
    end
end)

---@param metres number
---@return string
local function distanceText(metres)
    if Config.UseMPH then return ('%.2f mi'):format(metres / METRES_PER_MILE) end
    if metres < 1000 then return ('%d m'):format(math.floor(metres / 10 + 0.5) * 10) end

    return ('%.1f km'):format(metres / 1000)
end

---@return string? distance to the waypoint
local function getWaypoint(coords)
    if not IsWaypointActive() then return end

    local blip = GetFirstBlipInfoId(WAYPOINT)
    if not blip or blip == 0 then return end

    local point = GetBlipInfoIdCoord(blip)

    return distanceText(math.sqrt((point.x - coords.x) ^ 2 + (point.y - coords.y) ^ 2))
end

---@return string? name of the closest place of config.lua the player is in
local function getPlace(coords)
    local name, closest

    for _, place in ipairs(Config.Places) do
        local distance = math.sqrt((place.x - coords.x) ^ 2 + (place.y - coords.y) ^ 2)

        if distance <= (place.radius or 100.0) and (not closest or distance < closest) then
            name, closest = place.name, distance
        end
    end

    return name
end

CreateThread(function()
    while true do
        if isCompassShown() and Hud.menu.streets then
            local coords = GetEntityCoords(PlayerPedId())

            Hud.Send('streets', { left = getPlace(coords), right = getWaypoint(coords) })
        end

        Wait(750)
    end
end)
