-- ============================================================
-- AS_admin - Bridge de framework e inventario
-- Detecta ESX / QBCore / Qbox y ox_inventory / qb-inventory /
-- origen_inventory / quasar-inventory (qs-inventory) y expone
-- una API común protegida con pcall para que, si tu versión
-- concreta del inventario no tiene un export, no rompa el script.
-- ============================================================

Bridge = {}

local function resourceStarted(name)
    local s = GetResourceState(name)
    return s == 'started' or s == 'starting'
end

local function safeCall(fn, ...)
    local ok, a, b, c = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c
end

-- ---------- Framework ----------

local Framework = Config.Framework
local ESX, QBCore

CreateThread(function()
    if Framework == 'auto' then
        if resourceStarted('es_extended') then
            Framework = 'esx'
        elseif resourceStarted('qbx_core') then
            Framework = 'qbox'
        elseif resourceStarted('qb-core') then
            Framework = 'qb'
        else
            Framework = 'standalone'
        end
    end

    if Framework == 'esx' then
        local ok, obj = pcall(function() return exports['es_extended']:getSharedObject() end)
        if ok and obj then
            ESX = obj
        else
            TriggerEvent('esx:getSharedObject', function(o) ESX = o end)
        end
    elseif Framework == 'qb' then
        local ok, obj = pcall(function() return exports['qb-core']:GetCoreObject() end)
        if ok then QBCore = obj end
    elseif Framework == 'qbox' then
        QBCore = exports['qbx_core']
    end

    print(('[AS_admin] Framework detectado: %s'):format(Framework))
end)

function Bridge.GetFramework() return Framework end

-- ---------- Inventario ----------

local Inventory = Config.Inventory

CreateThread(function()
    if Inventory == 'auto' then
        if resourceStarted('ox_inventory') then
            Inventory = 'ox_inventory'
        elseif resourceStarted('origen_inventory') then
            Inventory = 'origen_inventory'
        elseif resourceStarted('qs-inventory') then
            Inventory = 'qs-inventory'
        elseif resourceStarted('quasar-inventory') then
            Inventory = 'quasar-inventory'
        elseif resourceStarted('qb-inventory') then
            Inventory = 'qb-inventory'
        else
            Inventory = 'standalone'
        end
    end
    print(('[AS_admin] Inventario detectado: %s'):format(Inventory))
end)

function Bridge.GetInventory() return Inventory end

-- ---------- Helpers de jugador ----------

function Bridge.GetIdentifier(src)
    local license, steam, any
    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        if id:sub(1, 8) == 'license:' and not license then license = id end
        if id:sub(1, 6) == 'steam:'   and not steam   then steam   = id end
        any = any or id
    end
    return license or steam or any
end

function Bridge.GetPlayerData(src)
    if Framework == 'esx' and ESX then
        return ESX.GetPlayerFromId(src)
    elseif Framework == 'qb' and QBCore and QBCore.Functions then
        return QBCore.Functions.GetPlayer(src)
    elseif Framework == 'qbox' then
        local ok, data = pcall(function() return exports.qbx_core:GetPlayer(src) end)
        if ok and data then return data end
    end
    return nil
end

function Bridge.GetPlayerName(src)
    return GetPlayerName(src) or ('ID %s'):format(src)
end

function Bridge.GetPlayerGroup(src)
    local player = Bridge.GetPlayerData(src)
    if Framework == 'esx' and player then
        if type(player.getGroup) == 'function' then return player.getGroup() end
        return player.group or 'user'
    elseif (Framework == 'qb' or Framework == 'qbox') and player then
        local pd = player.PlayerData or player
        -- QBCore/Qbox cambia el campo según versión:
        if pd.metadata and pd.metadata.admin then return pd.metadata.admin end
        if pd.permission then
            if type(pd.permission) == 'table' then return pd.permission[1] or 'user' end
            return pd.permission
        end
    end
    return 'user'
end

function Bridge.GetCharInfo(src)
    local player = Bridge.GetPlayerData(src)
    if not player then return nil end
    if Framework == 'esx' then
        return {
            firstname = (type(player.get) == 'function' and player.get('firstName')) or player.firstName,
            lastname  = (type(player.get) == 'function' and player.get('lastName'))  or player.lastName,
        }
    elseif Framework == 'qb' or Framework == 'qbox' then
        local pd = player.PlayerData or player
        local ci = pd.charinfo or {}
        return { firstname = ci.firstname, lastname = ci.lastname }
    end
    return nil
end

-- ---------- Dinero ----------

function Bridge.AddMoney(src, account, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false end
    local player = Bridge.GetPlayerData(src)
    if not player then return false end

    if Framework == 'esx' then
        if account == 'cash' or account == 'money' then
            safeCall(function() player.addMoney(amount) end); return true
        else
            safeCall(function() player.addAccountMoney(account, amount) end); return true
        end
    elseif Framework == 'qb' or Framework == 'qbox' then
        local funcs = player.Functions or player
        if funcs and funcs.AddMoney then
            safeCall(function() funcs.AddMoney(account, amount, 'AS_admin') end)
            return true
        end
    end
    return false
end

function Bridge.RemoveMoney(src, account, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false end
    local player = Bridge.GetPlayerData(src)
    if not player then return false end

    if Framework == 'esx' then
        if account == 'cash' or account == 'money' then
            safeCall(function() player.removeMoney(amount) end); return true
        else
            safeCall(function() player.removeAccountMoney(account, amount) end); return true
        end
    elseif Framework == 'qb' or Framework == 'qbox' then
        local funcs = player.Functions or player
        if funcs and funcs.RemoveMoney then
            safeCall(function() funcs.RemoveMoney(account, amount, 'AS_admin') end)
            return true
        end
    end
    return false
end

function Bridge.GetMoney(src)
    local out = {}
    local player = Bridge.GetPlayerData(src)
    if not player then return out end

    if Framework == 'esx' then
        out.cash = (type(player.getMoney) == 'function' and player.getMoney()) or 0
        local accs = (type(player.getAccounts) == 'function' and player.getAccounts()) or {}
        for _, acc in ipairs(accs) do out[acc.name] = acc.money end
    elseif Framework == 'qb' or Framework == 'qbox' then
        local pd = player.PlayerData or player
        if pd.money then for k, v in pairs(pd.money) do out[k] = v end end
    end
    return out
end

-- ---------- Items ----------

function Bridge.GiveItem(src, item, count, metadata)
    count = tonumber(count) or 1
    if count <= 0 then return false end

    if Inventory == 'ox_inventory' then
        local ok, res = pcall(function()
            return exports.ox_inventory:AddItem(src, item, count, metadata)
        end)
        return ok and (res == true or res == nil or type(res) == 'number') or false
    elseif Inventory == 'qb-inventory' then
        local ok, res = pcall(function()
            return exports['qb-inventory']:AddItem(src, item, count, false, metadata, 'AS_admin:give')
        end)
        return ok and (res == true or res == nil) or false
    elseif Inventory == 'origen_inventory' then
        local ok, res = pcall(function()
            return exports.origen_inventory:addItem(src, item, count, metadata)
        end)
        if ok then return res ~= false end
        return false
    elseif Inventory == 'qs-inventory' or Inventory == 'quasar-inventory' then
        local ok, res = pcall(function()
            return exports[Inventory]:AddItem(src, item, count, nil, metadata)
        end)
        return ok and (res == true or res == nil) or false
    end

    -- Fallback framework
    local player = Bridge.GetPlayerData(src)
    if Framework == 'esx' and player then
        safeCall(function() player.addInventoryItem(item, count) end)
        return true
    elseif (Framework == 'qb' or Framework == 'qbox') and player then
        local funcs = player.Functions or player
        if funcs and funcs.AddItem then
            safeCall(function() funcs.AddItem(item, count, false, metadata) end)
            return true
        end
    end
    return false
end

function Bridge.RemoveItem(src, item, count)
    count = tonumber(count) or 1
    if count <= 0 then return false end

    if Inventory == 'ox_inventory' then
        local ok, res = pcall(function() return exports.ox_inventory:RemoveItem(src, item, count) end)
        return ok and (res == true or res == nil) or false
    elseif Inventory == 'qb-inventory' then
        local ok, res = pcall(function()
            return exports['qb-inventory']:RemoveItem(src, item, count, false, 'AS_admin:remove')
        end)
        return ok and (res == true or res == nil) or false
    elseif Inventory == 'origen_inventory' then
        local ok, res = pcall(function() return exports.origen_inventory:removeItem(src, item, count) end)
        if ok then return res ~= false end
        return false
    elseif Inventory == 'qs-inventory' or Inventory == 'quasar-inventory' then
        local ok, res = pcall(function() return exports[Inventory]:RemoveItem(src, item, count) end)
        return ok and (res == true or res == nil) or false
    end

    local player = Bridge.GetPlayerData(src)
    if Framework == 'esx' and player then
        safeCall(function() player.removeInventoryItem(item, count) end)
        return true
    elseif (Framework == 'qb' or Framework == 'qbox') and player then
        local funcs = player.Functions or player
        if funcs and funcs.RemoveItem then
            safeCall(function() funcs.RemoveItem(item, count) end)
            return true
        end
    end
    return false
end

function Bridge.GetInventoryItems(src)
    -- Devuelve SIEMPRE un array de { name, count, metadata, label, slot } normalizado.
    local raw
    if Inventory == 'ox_inventory' then
        local ok, inv = pcall(function() return exports.ox_inventory:GetInventory(src) end)
        if ok and inv then
            raw = inv.items or inv
        end
    elseif Inventory == 'qb-inventory' then
        local ok, inv = pcall(function() return exports['qb-inventory']:GetInventory(src) end)
        if ok and inv then raw = inv.items or inv end
        if not raw then
            local player = Bridge.GetPlayerData(src)
            if player then raw = (player.PlayerData or player).items end
        end
    elseif Inventory == 'origen_inventory' then
        local ok, inv = pcall(function() return exports.origen_inventory:getInventory(src) end)
        if ok then raw = inv end
    elseif Inventory == 'qs-inventory' or Inventory == 'quasar-inventory' then
        local ok, inv = pcall(function() return exports[Inventory]:GetInventory(src) end)
        if ok then raw = inv end
    else
        local player = Bridge.GetPlayerData(src)
        if Framework == 'esx' and player then
            raw = player.inventory
        elseif (Framework == 'qb' or Framework == 'qbox') and player then
            raw = (player.PlayerData or player).items
        end
    end

    local out = {}
    if type(raw) == 'table' then
        for _, it in pairs(raw) do
            if type(it) == 'table' and (it.name or it.label or it.item) then
                out[#out + 1] = {
                    name     = it.name or it.label or it.item,
                    label    = it.label,
                    count    = it.count or it.amount or it.quantity or 1,
                    metadata = it.metadata or it.info or {},
                    slot     = it.slot,
                }
            end
        end
    end
    return out
end

function Bridge.OpenTargetInventory(adminSrc, targetSrc)
    if Inventory == 'ox_inventory' then
        local ok = pcall(function()
            exports.ox_inventory:forceOpenInventory(adminSrc, 'player', targetSrc)
        end)
        return ok
    elseif Inventory == 'qb-inventory' then
        local ok = pcall(function()
            TriggerClientEvent('qb-inventory:client:openInventory', adminSrc, Bridge.GetInventoryItems(targetSrc))
        end)
        return ok
    elseif Inventory == 'origen_inventory' then
        local ok = pcall(function()
            TriggerClientEvent('origen_inventory:client:OpenOtherInv', adminSrc, targetSrc)
        end)
        return ok
    elseif Inventory == 'qs-inventory' or Inventory == 'quasar-inventory' then
        local ok = pcall(function()
            exports[Inventory]:OpenInventoryById(adminSrc, targetSrc)
        end)
        return ok
    end
    return false
end
