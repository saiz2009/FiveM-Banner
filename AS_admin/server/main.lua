-- ============================================================
-- AS_admin - Server main
-- ============================================================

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
    if not fn then
        TriggerClientEvent('AS_admin:cbResult', src, reqId, nil)
        return
    end
    local result = { fn(src, ...) }
    TriggerClientEvent('AS_admin:cbResult', src, reqId, table.unpack(result))
end)

local function RegisterCallback(name, fn)
    callbacks[name] = fn
end

-- ---------- Apertura del menú ----------
local function openMenuFor(src)
    TriggerClientEvent('AS_admin:open', src)
    Logs.Add({ category = 'admin', msg = 'Abrió el panel AS_admin', player = src })
end

local function denyFor(src)
    TriggerClientEvent('chat:addMessage', src, {
        color = { 255, 30, 30 },
        multiline = true,
        args = { 'AS_admin', 'No tienes permisos para usar este comando.' }
    })
end

RegisterCommand(Config.Command or 'AS_adminmenu', function(source)
    if not IsAdmin(source) then return denyFor(source) end
    openMenuFor(source)
end, false)

-- Apertura desde el keybind del cliente
RegisterNetEvent('AS_admin:requestOpen', function()
    local src = source
    if not IsAdmin(src) then return denyFor(src) end
    openMenuFor(src)
end)

-- ---------- Callbacks expuestos ----------

RegisterCallback('getPlayers', function(src)
    local players = {}
    for _, id in ipairs(GetPlayers()) do
        local pid = tonumber(id)
        local ped = GetPlayerPed(pid)
        local coords = ped ~= 0 and GetEntityCoords(ped) or vector3(0, 0, 0)
        local ci = Bridge.GetCharInfo(pid) or {}
        players[#players + 1] = {
            id         = pid,
            name       = GetPlayerName(pid) or 'Unknown',
            identifier = Bridge.GetIdentifier(pid),
            ping       = GetPlayerPing(id),
            group      = Bridge.GetPlayerGroup(pid),
            firstname  = ci.firstname,
            lastname   = ci.lastname,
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

-- ---------- TP ----------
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

-- ---------- Salud / estado ----------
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

RegisterCallback('godmode', function(src, state)
    TriggerClientEvent('AS_admin:godmode', src, state and true or false)
    Logs.Add({ category = 'admin', msg = ('Godmode -> %s'):format(tostring(state)), player = src })
    return true
end)

RegisterCallback('kick', function(src, target, reason)
    target = tonumber(target); if not target then return false end
    DropPlayer(target, ('Kickeado por un admin: %s'):format(reason or 'Sin motivo'))
    Logs.Add({ category = 'admin', msg = ('Kick a %s (%s)'):format(target, reason or ''), player = src })
    return true
end)

RegisterCallback('ban', function(src, target, reason)
    -- Ban simple: solo dropea con un motivo claro. Para bans persistentes usa un script de bans dedicado.
    target = tonumber(target); if not target then return false end
    DropPlayer(target, ('Baneado por un admin: %s'):format(reason or 'Sin motivo'))
    Logs.Add({ category = 'admin', msg = ('Ban (drop) a %s (%s)'):format(target, reason or ''), player = src })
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

-- ---------- Vehículos ----------
RegisterCallback('spawnVehicle', function(src, model, target)
    target = tonumber(target) or src
    if not model or model == '' then return false end
    TriggerClientEvent('AS_admin:spawnVehicle', target, model)
    Logs.Add({ category = 'admin', msg = ('Spawn veh. "%s" para %s'):format(model, target), player = src })
    return true
end)

RegisterCallback('deleteVehicle', function(src, target)
    target = tonumber(target) or src
    TriggerClientEvent('AS_admin:deleteVehicle', target)
    Logs.Add({ category = 'admin', msg = ('Borró veh. de %s'):format(target), player = src })
    return true
end)

RegisterCallback('repairVehicle', function(src, target)
    target = tonumber(target) or src
    TriggerClientEvent('AS_admin:repairVehicle', target)
    return true
end)

-- ---------- Dinero / items ----------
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

-- ---------- Armas ----------
RegisterCallback('giveWeapon', function(src, target, weapon, ammo)
    target = tonumber(target); if not target then return false end
    if not weapon or weapon == '' then return false end
    TriggerClientEvent('AS_admin:giveWeapon', target, weapon, tonumber(ammo) or 250)
    Logs.Add({ category = 'admin', msg = ('Dio arma %s a %s'):format(weapon, target), player = src })
    return true
end)

RegisterCallback('removeWeapons', function(src, target)
    target = tonumber(target); if not target then return false end
    TriggerClientEvent('AS_admin:removeWeapons', target)
    Logs.Add({ category = 'admin', msg = ('Quitó todas las armas a %s'):format(target), player = src })
    return true
end)

-- ---------- Mundo (weather / time) ----------
RegisterCallback('setWeather', function(src, weather)
    weather = tostring(weather or 'CLEAR'):upper()
    for _, id in ipairs(GetPlayers()) do
        TriggerClientEvent('AS_admin:setWeather', tonumber(id), weather)
    end
    Logs.Add({ category = 'admin', msg = ('Weather -> %s'):format(weather), player = src })
    return true
end)

RegisterCallback('setTime', function(src, hour, minute)
    hour = tonumber(hour) or 12
    minute = tonumber(minute) or 0
    for _, id in ipairs(GetPlayers()) do
        TriggerClientEvent('AS_admin:setTime', tonumber(id), hour, minute)
    end
    Logs.Add({ category = 'admin', msg = ('Time -> %02d:%02d'):format(hour, minute), player = src })
    return true
end)

-- ---------- Logs ----------
RegisterCallback('getLogs', function(src, filter)
    return Logs.Get(filter)
end)

RegisterCallback('clearLogs', function(src)
    Logs.Clear()
    Logs.Add({ category = 'admin', msg = 'Logs limpiados', player = src })
    return true
end)

-- ---------- Anuncios ----------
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

RegisterCallback('dm', function(src, target, message)
    target = tonumber(target); if not target then return false end
    if not message or message == '' then return false end
    TriggerClientEvent('chat:addMessage', target, {
        color = { 255, 30, 30 },
        multiline = true,
        args = { ('[ADMIN → ID %s]'):format(src), message }
    })
    Logs.Add({ category = 'admin', msg = ('DM a %s: %s'):format(target, message), player = src })
    return true
end)
