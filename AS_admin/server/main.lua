-- ============================================================
-- AS_admin - Server main
-- ============================================================

local RESOURCE = GetCurrentResourceName()

-- ---------- Permisos ----------
local function identifiersMatch(src)
    local list = {}
    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        list[id] = true
    end
    for _, id in ipairs(Config.Admins or {}) do
        if list[id] then return true end
    end
    return false
end

local function IsAdmin(src)
    if not src or src <= 0 then return false end
    if IsPlayerAceAllowed(src, Config.AcePermission or 'AS_admin') then
        return true
    end
    if identifiersMatch(src) then return true end
    local group = Bridge.GetPlayerGroup(src)
    if group and Config.AdminGroups and Config.AdminGroups[tostring(group)] then
        return true
    end
    return false
end

exports('IsAdmin', IsAdmin)

-- ---------- Callback util ----------
local callbacks = {}
RegisterNetEvent('AS_admin:cb', function(name, reqId, ...)
    local src = source
    if not IsAdmin(src) then return end
    local fn = callbacks[name]
    if not fn then return end
    local result = { fn(src, ...) }
    TriggerClientEvent('AS_admin:cbResult', src, reqId, table.unpack(result))
end)

local function RegisterCallback(name, fn)
    callbacks[name] = fn
end

-- ---------- Comando /AS_adminmenu ----------
RegisterCommand(Config.Command or 'AS_adminmenu', function(source)
    if not IsAdmin(source) then
        TriggerClientEvent('chat:addMessage', source, {
            color = { 255, 30, 30 },
            multiline = true,
            args = { 'AS_admin', 'No tienes permisos para usar este comando.' }
        })
        return
    end
    TriggerClientEvent('AS_admin:open', source)
    Logs.Add({ category = 'admin', msg = 'Abrió el panel AS_admin', player = source })
end, false)

-- ---------- Callbacks expuestos ----------

RegisterCallback('getPlayers', function(src)
    local players = {}
    for _, id in ipairs(GetPlayers()) do
        local pid = tonumber(id)
        local data = Bridge.GetPlayerData(pid)
        local ped = GetPlayerPed(pid)
        local coords = ped ~= 0 and GetEntityCoords(ped) or vector3(0, 0, 0)
        local firstname, lastname
        if data then
            if data.PlayerData and data.PlayerData.charinfo then
                firstname = data.PlayerData.charinfo.firstname
                lastname  = data.PlayerData.charinfo.lastname
            elseif data.get then
                firstname = data.get('firstName')
                lastname  = data.get('lastName')
            end
        end
        players[#players + 1] = {
            id         = pid,
            name       = GetPlayerName(pid) or 'Unknown',
            identifier = Bridge.GetIdentifier(pid),
            ping       = GetPlayerPing(id),
            group      = Bridge.GetPlayerGroup(pid),
            firstname  = firstname,
            lastname   = lastname,
            coords     = { x = coords.x, y = coords.y, z = coords.z },
        }
    end
    table.sort(players, function(a, b) return a.id < b.id end)
    return players
end)

RegisterCallback('getMe', function(src)
    return {
        id = src,
        name = GetPlayerName(src),
        framework = Bridge.GetFramework(),
        inventory = Bridge.GetInventory(),
    }
end)

RegisterCallback('teleportToPlayer', function(src, target)
    target = tonumber(target); if not target then return false end
    local ped = GetPlayerPed(target)
    if not ped or ped == 0 then return false end
    local coords = GetEntityCoords(ped)
    TriggerClientEvent('AS_admin:setCoords', src, coords.x, coords.y, coords.z + 0.5)
    Logs.Add({ category = 'admin', msg = ('TP hacia jugador %s'):format(target), player = src })
    return true
end)

RegisterCallback('bringPlayer', function(src, target)
    target = tonumber(target); if not target then return false end
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local coords = GetEntityCoords(ped)
    TriggerClientEvent('AS_admin:setCoords', target, coords.x + 1.0, coords.y + 1.0, coords.z)
    Logs.Add({ category = 'admin', msg = ('Trajo al jugador %s'):format(target), player = src })
    return true
end)

RegisterCallback('teleportToCoords', function(src, x, y, z)
    TriggerClientEvent('AS_admin:setCoords', src, tonumber(x) or 0.0, tonumber(y) or 0.0, tonumber(z) or 72.0)
    return true
end)

RegisterCallback('teleportToWaypoint', function(src)
    TriggerClientEvent('AS_admin:tpWaypoint', src)
    return true
end)

RegisterCallback('revive', function(src, target)
    target = tonumber(target); if not target then return false end
    TriggerClientEvent('AS_admin:revive', target)
    Logs.Add({ category = 'admin', msg = ('Revivió al jugador %s'):format(target), player = src })
    return true
end)

RegisterCallback('reviveAll', function(src)
    for _, id in ipairs(GetPlayers()) do
        TriggerClientEvent('AS_admin:revive', tonumber(id))
    end
    Logs.Add({ category = 'admin', msg = 'Revivió a TODOS', player = src })
    return true
end)

RegisterCallback('heal', function(src, target)
    target = tonumber(target); if not target then return false end
    TriggerClientEvent('AS_admin:heal', target)
    Logs.Add({ category = 'admin', msg = ('Curó al jugador %s'):format(target), player = src })
    return true
end)

RegisterCallback('freeze', function(src, target, state)
    target = tonumber(target); if not target then return false end
    TriggerClientEvent('AS_admin:freeze', target, state and true or false)
    Logs.Add({ category = 'admin', msg = ('Freeze %s -> %s'):format(target, tostring(state)), player = src })
    return true
end)

RegisterCallback('kick', function(src, target, reason)
    target = tonumber(target); if not target then return false end
    DropPlayer(target, ('Kickeado por un admin: %s'):format(reason or 'Sin motivo'))
    Logs.Add({ category = 'admin', msg = ('Kick a %s (%s)'):format(target, reason or ''), player = src })
    return true
end)

RegisterCallback('spectate', function(src, target)
    target = tonumber(target); if not target then return false end
    TriggerClientEvent('AS_admin:spectate', src, target)
    Logs.Add({ category = 'admin', msg = ('Spectate a %s'):format(target), player = src })
    return true
end)

RegisterCallback('noclip', function(src, state)
    TriggerClientEvent('AS_admin:noclip', src, state and true or false)
    return true
end)

RegisterCallback('spawnVehicle', function(src, model, target)
    target = tonumber(target) or src
    if not model or model == '' then return false end
    TriggerClientEvent('AS_admin:spawnVehicle', target, model)
    Logs.Add({ category = 'admin', msg = ('Spawn veh. "%s" para %s'):format(model, target), player = src })
    return true
end)

RegisterCallback('giveMoney', function(src, target, account, amount)
    target = tonumber(target); if not target then return false end
    local ok = Bridge.AddMoney(target, account, tonumber(amount) or 0)
    Logs.Add({ category = 'money', msg = ('+%s %s a %s'):format(amount, account, target), player = src })
    return ok
end)

RegisterCallback('removeMoney', function(src, target, account, amount)
    target = tonumber(target); if not target then return false end
    local ok = Bridge.RemoveMoney(target, account, tonumber(amount) or 0)
    Logs.Add({ category = 'money', msg = ('-%s %s a %s'):format(amount, account, target), player = src })
    return ok
end)

RegisterCallback('giveItem', function(src, target, item, count)
    target = tonumber(target); if not target then return false end
    local ok = Bridge.GiveItem(target, item, tonumber(count) or 1)
    Logs.Add({ category = 'item', msg = ('+%s x%s a %s'):format(item, count, target), player = src })
    return ok
end)

RegisterCallback('removeItem', function(src, target, item, count)
    target = tonumber(target); if not target then return false end
    local ok = Bridge.RemoveItem(target, item, tonumber(count) or 1)
    Logs.Add({ category = 'item', msg = ('-%s x%s a %s'):format(item, count, target), player = src })
    return ok
end)

RegisterCallback('viewInventory', function(src, target)
    target = tonumber(target); if not target then return false end
    if Bridge.OpenTargetInventory(src, target) then
        Logs.Add({ category = 'admin', msg = ('Abrió inventario de %s'):format(target), player = src })
        TriggerClientEvent('AS_admin:close', src)
        return true
    end
    -- Fallback: mandar el listado al NUI para mostrarlo como tabla
    local items = Bridge.GetInventoryItems(target) or {}
    TriggerClientEvent('AS_admin:showInventory', src, target, items)
    return true
end)

RegisterCallback('getLogs', function(src, filter)
    return Logs.Get(filter)
end)

RegisterCallback('clearLogs', function(src)
    Logs.Clear()
    Logs.Add({ category = 'admin', msg = 'Logs limpiados', player = src })
    return true
end)

RegisterCallback('announce', function(src, message)
    message = tostring(message or '')
    if message == '' then return false end
    for _, id in ipairs(GetPlayers()) do
        TriggerClientEvent('chat:addMessage', tonumber(id), {
            color = { 255, 30, 30 },
            multiline = true,
            args = { '[ADMIN]', message }
        })
    end
    Logs.Add({ category = 'admin', msg = ('Anuncio: %s'):format(message), player = src })
    return true
end)

-- ---------- Seguridad: cualquier evento que modifica cosas pasa por AS_admin:cb arriba ----------
