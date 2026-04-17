-- ============================================================
-- AS_admin - Client main
-- ============================================================

local uiOpen = false
local callbackId = 0
local pending = {}

-- ---------- Callback client -> server ----------
local function ServerCallback(name, cb, ...)
    callbackId = callbackId + 1
    pending[callbackId] = cb or function() end
    TriggerServerEvent('AS_admin:cb', name, callbackId, ...)
end

RegisterNetEvent('AS_admin:cbResult', function(reqId, ...)
    local cb = pending[reqId]
    if cb then
        pending[reqId] = nil
        cb(...)
    end
end)

-- ---------- UI ----------
local function SetUI(state)
    uiOpen = state
    SetNuiFocus(state, state)
    SendNUIMessage({ action = state and 'open' or 'close' })
end

RegisterNetEvent('AS_admin:open', function()
    SetUI(true)
    ServerCallback('getMe', function(me)
        SendNUIMessage({ action = 'me', data = me })
    end)
    ServerCallback('getPlayers', function(players)
        SendNUIMessage({ action = 'players', data = players })
    end)
end)

RegisterNetEvent('AS_admin:close', function()
    SetUI(false)
end)

RegisterNUICallback('close', function(_, cb)
    SetUI(false); cb({ ok = true })
end)

-- Bridge NUI -> servidor
RegisterNUICallback('call', function(data, cb)
    local name = data.name
    local args = data.args or {}
    ServerCallback(name, function(...)
        cb({ ok = true, result = { ... } })
    end, table.unpack(args))
end)

-- ---------- Comando y keymap ----------
RegisterCommand('AS_adminmenu_client_open', function()
    TriggerServerEvent('AS_admin:cb', 'noop', 0) -- mantiene vivo el canal
    ExecuteCommand(Config.Command or 'AS_adminmenu')
end, false)

RegisterKeyMapping('AS_adminmenu_client_open', 'Abrir AS_admin menu', 'keyboard', Config.Keybind or 'F6')

-- ---------- Acciones que el server manda al cliente ----------

RegisterNetEvent('AS_admin:setCoords', function(x, y, z)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    local entity = veh ~= 0 and veh or ped
    RequestCollisionAtCoord(x + 0.0, y + 0.0, z + 0.0)
    SetEntityCoords(entity, x + 0.0, y + 0.0, z + 0.0, false, false, false, true)
end)

RegisterNetEvent('AS_admin:tpWaypoint', function()
    local wp = GetFirstBlipInfoId(8)
    if not DoesBlipExist(wp) then
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName('AS_admin: pon un waypoint primero.')
        EndTextCommandThefeedPostTicker(false, false)
        return
    end
    local coords = GetBlipInfoIdCoord(wp)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    local entity = veh ~= 0 and veh or ped
    local z = 72.0
    for i = 0, 100, 5 do
        SetEntityCoords(entity, coords.x, coords.y, i + 0.0, false, false, false, true)
        Wait(0)
        local found, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, i + 0.0, false)
        if found then z = groundZ; break end
    end
    SetEntityCoords(entity, coords.x, coords.y, z + 0.5, false, false, false, true)
end)

RegisterNetEvent('AS_admin:revive', function()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, GetEntityHeading(ped), true, false)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPlayerInvincible(PlayerId(), false)
    ClearPedBloodDamage(ped)
    SetEntityMaxHealth(ped, 200)
end)

RegisterNetEvent('AS_admin:heal', function()
    local ped = PlayerPedId()
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, 100)
    ClearPedBloodDamage(ped)
end)

RegisterNetEvent('AS_admin:freeze', function(state)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, state)
    if state then
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName('Has sido congelado por un admin.')
        EndTextCommandThefeedPostTicker(false, false)
    end
end)

RegisterNetEvent('AS_admin:spawnVehicle', function(model)
    local hash = type(model) == 'string' and GetHashKey(model) or model
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName('Modelo no válido: ' .. tostring(model))
        EndTextCommandThefeedPostTicker(false, false)
        return
    end
    RequestModel(hash)
    local timeout = GetGameTimer() + 8000
    while not HasModelLoaded(hash) and GetGameTimer() < timeout do Wait(10) end
    if not HasModelLoaded(hash) then return end

    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local vehicle = CreateVehicle(hash, coords.x + 2.0, coords.y + 2.0, coords.z, heading, true, false)
    SetPedIntoVehicle(ped, vehicle, -1)
    SetVehicleEngineOn(vehicle, true, true, false)
    SetModelAsNoLongerNeeded(hash)
end)

RegisterNetEvent('AS_admin:showInventory', function(targetId, items)
    SendNUIMessage({ action = 'showInventory', target = targetId, items = items })
end)
