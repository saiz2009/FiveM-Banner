-- ============================================================
-- AS_admin - Client main
-- ============================================================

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
local function setUIFocus(state)
    SetNuiFocus(state, state)
end

RegisterNetEvent('AS_admin:open', function()
    setUIFocus(true)
    SendNUIMessage({ action = 'open' })
    ServerCallback('getMe', function(me)
        SendNUIMessage({ action = 'me', data = me })
    end)
    ServerCallback('getPlayers', function(players)
        SendNUIMessage({ action = 'players', data = players })
    end)
end)

RegisterNetEvent('AS_admin:close', function()
    setUIFocus(false)
    SendNUIMessage({ action = 'close' })
end)

RegisterNUICallback('close', function(_, cb)
    setUIFocus(false)
    SendNUIMessage({ action = 'close' })
    cb({ ok = true })
end)

-- Bridge NUI -> servidor
RegisterNUICallback('call', function(data, cb)
    local name = data.name
    local args = data.args or {}
    ServerCallback(name, function(...)
        cb({ ok = true, result = { ... } })
    end, table.unpack(args))
end)

-- ---------- Comando y keybind ----------
RegisterCommand('AS_adminmenu_open', function()
    TriggerServerEvent('AS_admin:requestOpen')
end, false)

RegisterKeyMapping('AS_adminmenu_open', 'Abrir panel AS_admin', 'keyboard', Config.Keybind or 'F6')

-- ---------- Acciones que el servidor manda al cliente ----------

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
    for i = 0, 800, 25 do
        SetEntityCoords(entity, coords.x, coords.y, i + 0.0, false, false, false, true)
        Wait(5)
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
    TriggerEvent('hospital:client:Revive')
    TriggerEvent('esx_ambulancejob:revive')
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

local godmodeOn = false
CreateThread(function()
    while true do
        if godmodeOn then
            local ped = PlayerPedId()
            SetEntityInvincible(ped, true)
            SetPlayerInvincible(PlayerId(), true)
            SetEntityHealth(ped, GetEntityMaxHealth(ped))
            SetPedArmour(ped, 100)
            ClearPedBloodDamage(ped)
            Wait(500)
        else
            Wait(1000)
        end
    end
end)

RegisterNetEvent('AS_admin:godmode', function(state)
    godmodeOn = state and true or false
    if not state then
        local ped = PlayerPedId()
        SetEntityInvincible(ped, false)
        SetPlayerInvincible(PlayerId(), false)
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

RegisterNetEvent('AS_admin:deleteVehicle', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        veh = GetClosestVehicle(GetEntityCoords(ped).x, GetEntityCoords(ped).y, GetEntityCoords(ped).z, 5.0, 0, 71)
    end
    if veh ~= 0 and DoesEntityExist(veh) then
        SetEntityAsMissionEntity(veh, true, true)
        DeleteVehicle(veh)
    end
end)

RegisterNetEvent('AS_admin:repairVehicle', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then
        SetVehicleFixed(veh)
        SetVehicleDeformationFixed(veh)
        SetVehicleEngineHealth(veh, 1000.0)
        SetVehicleBodyHealth(veh, 1000.0)
        SetVehiclePetrolTankHealth(veh, 1000.0)
        SetVehicleDirtLevel(veh, 0.0)
    end
end)

RegisterNetEvent('AS_admin:giveWeapon', function(weapon, ammo)
    local hash = type(weapon) == 'string' and GetHashKey(weapon) or weapon
    local ped = PlayerPedId()
    GiveWeaponToPed(ped, hash, tonumber(ammo) or 250, false, true)
end)

RegisterNetEvent('AS_admin:removeWeapons', function()
    local ped = PlayerPedId()
    RemoveAllPedWeapons(ped, true)
end)

RegisterNetEvent('AS_admin:setWeather', function(weather)
    if not weather or weather == '' then return end
    SetWeatherTypeOverTime(weather, 5.0)
    SetWeatherTypePersist(weather)
    SetWeatherTypeNow(weather)
    SetWeatherTypeNowPersist(weather)
end)

RegisterNetEvent('AS_admin:setTime', function(hour, minute)
    NetworkOverrideClockTime(tonumber(hour) or 12, tonumber(minute) or 0, 0)
end)

RegisterNetEvent('AS_admin:showInventory', function(targetId, items)
    SendNUIMessage({ action = 'showInventory', target = targetId, items = items })
end)
