local map = require 'client.map'
local language = require 'language'
local session
local sequence = 0
local spawning = false
local unfinishedCharacter

local function close()
    if not session then return end
    session = nil
    map.close()
    SendNUIMessage({type = 'close'})
    SetNuiFocus(false, false)
end

exports('CloseSelector', close)

exports('OpenSelector', function(markers, brand)
    if session or spawning or type(markers) ~= 'table' or #markers == 0 then return false end
    for i = 1, #markers do
        local point = markers[i]
        if type(point) ~= 'table' or type(point.key) ~= 'string' or type(point.x) ~= 'number'
            or type(point.y) ~= 'number' then return false end
    end
    sequence = sequence + 1
    local current = {
        owner = GetInvokingResource(),
        message = {type = 'open', session = sequence, index = 1, markers = markers, brand = brand or 'Kartal Studio V'},
    }
    session = current
    local ok, opened = pcall(map.open, markers, function() return session == current end)
    if not ok or not opened then
        if session == current then
            map.close()
            session = nil
        end
        return false
    end
    current.ready = true
    SetNuiFocus(true, true)
    SendNUIMessage(current.message)
    CreateThread(function()
        while session == current do
            map.draw()
            Wait(0)
        end
    end)
    return true
end)

RegisterNUICallback('ready', function(_, cb)
    -- Send the dictionary once per NUI load, before replaying any pending screen.
    SendNUIMessage({type = 'locale', locale = language.code, ui = language.ui})
    cb(true)
    if session and session.ready then SendNUIMessage(session.message) end
end)

RegisterNUICallback('map', function(data, cb)
    if not session or not session.ready or session.submitted or type(data) ~= 'table'
        or data.session ~= session.message.session then return cb(false) end
    if data.back == true then
        cb(true)
        close()
        TriggerEvent('akr_spawn:client:cancelled')
        return
    end
    local index = data.index
    if type(index) ~= 'number' or index % 1 ~= 0 then return cb(false) end
    local marker = session.message.markers[index]
    if not marker then return cb(false) end
    if index ~= session.message.index then
        if not map.highlight(index) then return cb(false) end
        session.message.index = index
    end
    if data.confirm ~= true then return cb(true) end
    session.submitted = true
    cb(true)
    -- Local notification only. The server must resolve this key again before Login.
    TriggerEvent('akr_spawn:client:selected', marker.key)
end)

local function enterWorld(destination)
    local pos = destination.coords
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)
    RequestCollisionAtCoord(pos.x, pos.y, pos.z)
    SetEntityCoords(ped, pos.x, pos.y, pos.z, false, false, false, false)
    SetEntityHeading(ped, pos.w)
    local deadline = GetGameTimer() + 5000
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < deadline do
        RequestCollisionAtCoord(pos.x, pos.y, pos.z)
        Wait(50)
    end
    FreezeEntityPosition(ped, false)
    TriggerServerEvent('QBCore:Server:OnPlayerLoaded')
    TriggerEvent('QBCore:Client:OnPlayerLoaded')
    if destination.propertyId then
        TriggerServerEvent('qbx_properties:server:enterProperty', {id = destination.propertyId, isSpawn = true})
    end
    DoScreenFadeIn(800)
end

exports('Spawn', function(result, citizenId)
    if spawning or type(result) ~= 'table' or not result.ok then return false end
    if not result.created and (not result.destination or not result.destination.coords) then return false end
    close()
    spawning = true
    unfinishedCharacter = result.resumeEditor and citizenId or nil
    if result.created then
        TriggerEvent('apartments:client:setupSpawnUI')
    else
        enterWorld(result.destination)
    end
    spawning = false
    return true
end)

-- After a disconnect in the editor, the apartment already exists and
-- qbx_properties will not run its first-character flow a second time.
AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
    local id = unfinishedCharacter
    if not id then return end
    unfinishedCharacter = nil
    local deadline = GetGameTimer() + 8000
    repeat Wait(100) until IsScreenFadedIn() or GetGameTimer() > deadline
    local player = exports.qbx_core:GetPlayerData()
    if not session and player and player.citizenid == id and LocalPlayer.state.isLoggedIn then
        TriggerEvent('qb-clothes:client:CreateFirstCharacter')
    end
end)

AddEventHandler('QBCore:Client:OnPlayerUnload', function()
    unfinishedCharacter = nil
    close()
end)

AddEventHandler('onResourceStop', function(name)
    if session and (name == session.owner or name == GetCurrentResourceName()) then close() end
    if name == GetCurrentResourceName() and spawning then
        FreezeEntityPosition(PlayerPedId(), false)
        DoScreenFadeIn(0)
    end
end)
