-- ============================================================
-- AS_admin - Bridge de framework e inventario
-- Detecta ESX / QBCore / Qbox y ox_inventory / qb-inventory /
-- origen_inventory / quasar-inventory y expone una API común.
-- ============================================================

Bridge = {}

local function resourceStarted(name)
    return GetResourceState(name) == 'started' or GetResourceState(name) == 'starting'
end

-- ---------- Framework ----------

local Framework = Config.Framework
local ESX, QBCore

CreateThread(function()
    if Framework == 'auto' then
        if resourceStarted('es_extended') then
            Framework = 'esx'
        elseif resourceStarted('qb-core') then
            Framework = 'qb'
        elseif resourceStarted('qbx_core') then
            Framework = 'qbox'
        else
            Framework = 'standalone'
        end
    end

    if Framework == 'esx' then
        local ok, export = pcall(function() return exports['es_extended']:getSharedObject() end)
        if ok then ESX = export end
        if not ESX then
            TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)
        end
    elseif Framework == 'qb' then
        QBCore = exports['qb-core']:GetCoreObject()
    elseif Framework == 'qbox' then
        -- qbx_core expone funciones como en QBCore en su mayoría
        QBCore = exports['qbx_core']
    end

    print(('[AS_admin] Framework detectado: %s'):format(Framework))
end)

function Bridge.GetFramework()
    return Framework
end

-- ---------- Inventario ----------

local Inventory = Config.Inventory

CreateThread(function()
    if Inventory == 'auto' then
        if resourceStarted('ox_inventory') then
            Inventory = 'ox_inventory'
        elseif resourceStarted('qb-inventory') then
            Inventory = 'qb-inventory'
        elseif resourceStarted('origen_inventory') then
            Inventory = 'origen_inventory'
        elseif resourceStarted('quasar-inventory') or resourceStarted('qs-inventory') then
            Inventory = resourceStarted('qs-inventory') and 'qs-inventory' or 'quasar-inventory'
        else
            Inventory = 'standalone'
        end
    end
    print(('[AS_admin] Inventario detectado: %s'):format(Inventory))
end)

function Bridge.GetInventory()
    return Inventory
end

-- ---------- Helpers de jugador ----------

function Bridge.GetIdentifier(src)
    -- Devuelve el identifier license: del jugador (fallback a steam: o el primero disponible)
    local license, steam, any
    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        if id:sub(1, 8) == 'license:' and not license then license = id end
        if id:sub(1, 6) == 'steam:' and not steam then steam = id end
        any = any or id
    end
    return license or steam or any
end

function Bridge.GetPlayerData(src)
    if Framework == 'esx' and ESX then
        return ESX.GetPlayerFromId(src)
    elseif (Framework == 'qb' or Framework == 'qbox') and QBCore then
        if QBCore.Functions and QBCore.Functions.GetPlayer then
            return QBCore.Functions.GetPlayer(src)
        elseif QBCore.GetPlayer then -- qbx export style
            return QBCore:GetPlayer(src)
        end
    end
    return nil
end

function Bridge.GetPlayerName(src)
    return GetPlayerName(src) or ('ID %s'):format(src)
end

function Bridge.GetPlayerGroup(src)
    local player = Bridge.GetPlayerData(src)
    if Framework == 'esx' and player then
        return player.getGroup and player:getGroup() or player.group or 'user'
    elseif (Framework == 'qb' or Framework == 'qbox') and player then
        if player.PlayerData and player.PlayerData.metadata then
            return player.PlayerData.metadata.admin or (player.PlayerData.permission or 'user')
        end
    end
    return 'user'
end

-- ---------- Dinero ----------

function Bridge.AddMoney(src, account, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false end
    local player = Bridge.GetPlayerData(src)

    if Framework == 'esx' and player then
        if account == 'cash' then
            player.addMoney(amount)
        elseif account == 'bank' then
            player.addAccountMoney('bank', amount)
        elseif account == 'black_money' then
            player.addAccountMoney('black_money', amount)
        else
            player.addAccountMoney(account, amount)
        end
        return true
    elseif (Framework == 'qb' or Framework == 'qbox') and player then
        local funcs = player.Functions or player
        if funcs.AddMoney then
            return funcs.AddMoney(account, amount, 'AS_admin') and true or true
        end
    end
    return false
end

function Bridge.RemoveMoney(src, account, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false end
    local player = Bridge.GetPlayerData(src)

    if Framework == 'esx' and player then
        if account == 'cash' then
            player.removeMoney(amount)
        elseif account == 'bank' then
            player.removeAccountMoney('bank', amount)
        else
            player.removeAccountMoney(account, amount)
        end
        return true
    elseif (Framework == 'qb' or Framework == 'qbox') and player then
        local funcs = player.Functions or player
        if funcs.RemoveMoney then
            return funcs.RemoveMoney(account, amount, 'AS_admin') and true or true
        end
    end
    return false
end

function Bridge.GetMoney(src)
    local out = {}
    local player = Bridge.GetPlayerData(src)

    if Framework == 'esx' and player then
        out.cash = player.getMoney and player.getMoney() or 0
        for _, acc in ipairs(player.getAccounts and player.getAccounts() or {}) do
            out[acc.name] = acc.money
        end
    elseif (Framework == 'qb' or Framework == 'qbox') and player then
        local pd = player.PlayerData or player
        if pd.money then
            for k, v in pairs(pd.money) do out[k] = v end
        end
    end
    return out
end

-- ---------- Items ----------

function Bridge.GiveItem(src, item, count, metadata)
    count = tonumber(count) or 1
    if Inventory == 'ox_inventory' then
        return exports.ox_inventory:AddItem(src, item, count, metadata) and true or false
    elseif Inventory == 'qb-inventory' then
        local ok = exports['qb-inventory']:AddItem(src, item, count, false, metadata, 'AS_admin:give')
        return ok and true or false
    elseif Inventory == 'origen_inventory' then
        return exports.origen_inventory:addItem(src, item, count, metadata) and true or false
    elseif Inventory == 'quasar-inventory' or Inventory == 'qs-inventory' then
        local res = Inventory == 'qs-inventory' and 'qs-inventory' or 'quasar-inventory'
        return exports[res]:AddItem(src, item, count, nil, metadata) and true or false
    else
        -- Fallback a framework
        local player = Bridge.GetPlayerData(src)
        if Framework == 'esx' and player then
            player.addInventoryItem(item, count)
            return true
        elseif (Framework == 'qb' or Framework == 'qbox') and player then
            local funcs = player.Functions or player
            if funcs.AddItem then
                return funcs.AddItem(item, count, false, metadata) and true or true
            end
        end
    end
    return false
end

function Bridge.RemoveItem(src, item, count)
    count = tonumber(count) or 1
    if Inventory == 'ox_inventory' then
        return exports.ox_inventory:RemoveItem(src, item, count) and true or false
    elseif Inventory == 'qb-inventory' then
        return exports['qb-inventory']:RemoveItem(src, item, count, false, 'AS_admin:remove') and true or false
    elseif Inventory == 'origen_inventory' then
        return exports.origen_inventory:removeItem(src, item, count) and true or false
    elseif Inventory == 'quasar-inventory' or Inventory == 'qs-inventory' then
        local res = Inventory == 'qs-inventory' and 'qs-inventory' or 'quasar-inventory'
        return exports[res]:RemoveItem(src, item, count) and true or false
    else
        local player = Bridge.GetPlayerData(src)
        if Framework == 'esx' and player then
            player.removeInventoryItem(item, count)
            return true
        elseif (Framework == 'qb' or Framework == 'qbox') and player then
            local funcs = player.Functions or player
            if funcs.RemoveItem then
                return funcs.RemoveItem(item, count) and true or true
            end
        end
    end
    return false
end

function Bridge.GetInventoryItems(src)
    if Inventory == 'ox_inventory' then
        return exports.ox_inventory:GetInventoryItems(src) or exports.ox_inventory:Inventory(src) and exports.ox_inventory:Inventory(src).items or {}
    elseif Inventory == 'qb-inventory' then
        local ok, items = pcall(function() return exports['qb-inventory']:GetInventory(src) end)
        if ok and items then return items.items or items end
        return {}
    elseif Inventory == 'origen_inventory' then
        local ok, items = pcall(function() return exports.origen_inventory:getInventory(src) end)
        return ok and items or {}
    elseif Inventory == 'quasar-inventory' or Inventory == 'qs-inventory' then
        local res = Inventory == 'qs-inventory' and 'qs-inventory' or 'quasar-inventory'
        local ok, items = pcall(function() return exports[res]:GetInventory(src) end)
        return ok and items or {}
    else
        local player = Bridge.GetPlayerData(src)
        if Framework == 'esx' and player then
            return player.inventory or {}
        elseif (Framework == 'qb' or Framework == 'qbox') and player then
            return (player.PlayerData or player).items or {}
        end
    end
    return {}
end

function Bridge.OpenTargetInventory(adminSrc, targetSrc)
    if Inventory == 'ox_inventory' then
        exports.ox_inventory:forceOpenInventory(adminSrc, 'player', targetSrc)
        return true
    elseif Inventory == 'qb-inventory' then
        TriggerClientEvent('qb-inventory:client:giveAnimOther', adminSrc)
        TriggerClientEvent('qb-inventory:client:openInventory', adminSrc, Bridge.GetInventoryItems(targetSrc))
        return true
    elseif Inventory == 'origen_inventory' then
        TriggerClientEvent('origen_inventory:client:OpenOtherInv', adminSrc, targetSrc)
        return true
    elseif Inventory == 'quasar-inventory' or Inventory == 'qs-inventory' then
        local res = Inventory == 'qs-inventory' and 'qs-inventory' or 'quasar-inventory'
        exports[res]:OpenInventoryById(adminSrc, targetSrc)
        return true
    end
    return false
end
