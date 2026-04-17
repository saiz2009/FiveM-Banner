-- ============================================================
-- AS_admin - Sistema de logs
-- Almacena logs en memoria + fichero y los expone al panel admin.
-- Cualquier otro recurso puede enviar logs con:
--   TriggerEvent('AS_admin:log', { category = 'robbery', msg = 'Jugador 3 robó la tienda X', player = 3 })
-- O también escuchamos eventos habituales de frameworks/scripts comunes.
-- ============================================================

Logs = {}

local buffer = {}
local maxInMemory = (Config.Logs and Config.Logs.maxInMemory) or 500
local logFile = (Config.Logs and Config.Logs.file) or 'as_admin_logs.json'

local function nowStamp()
    return os.date('%Y-%m-%d %H:%M:%S')
end

local function persist()
    if not (Config.Logs and Config.Logs.saveToFile) then return end
    local ok, encoded = pcall(json.encode, buffer)
    if ok and encoded then
        SaveResourceFile(GetCurrentResourceName(), logFile, encoded, -1)
    end
end

local function loadFromDisk()
    if not (Config.Logs and Config.Logs.saveToFile) then return end
    local raw = LoadResourceFile(GetCurrentResourceName(), logFile)
    if not raw or raw == '' then return end
    local ok, decoded = pcall(json.decode, raw)
    if ok and type(decoded) == 'table' then
        buffer = decoded
    end
end

CreateThread(loadFromDisk)

function Logs.Add(entry)
    entry = entry or {}
    entry.category = entry.category or 'admin'
    entry.msg = tostring(entry.msg or '')
    entry.time = entry.time or nowStamp()
    entry.player = entry.player
    entry.playerName = entry.playerName
    if entry.player and not entry.playerName then
        entry.playerName = GetPlayerName(entry.player)
    end

    table.insert(buffer, 1, entry)
    if #buffer > maxInMemory then
        for i = #buffer, maxInMemory + 1, -1 do buffer[i] = nil end
    end
    persist()
end

function Logs.Get(filter)
    if not filter or (not filter.category and not filter.search) then
        return buffer
    end
    local out = {}
    local needle = filter.search and filter.search:lower() or nil
    for _, e in ipairs(buffer) do
        local matchCat = not filter.category or filter.category == 'all' or e.category == filter.category
        local matchSearch = not needle or (e.msg and e.msg:lower():find(needle, 1, true))
            or (e.playerName and e.playerName:lower():find(needle, 1, true))
        if matchCat and matchSearch then
            out[#out + 1] = e
        end
    end
    return out
end

function Logs.Clear()
    buffer = {}
    persist()
end

-- ---------- Hook público para otros scripts ----------
RegisterNetEvent('AS_admin:log', function(entry)
    -- Si viene desde cliente, src es el jugador; si viene de otro servidor-side, source=0 o nil
    local src = source
    if type(entry) ~= 'table' then entry = { msg = tostring(entry) } end
    if src and src > 0 and not entry.player then
        entry.player = src
    end
    Logs.Add(entry)
end)

-- ---------- Listeners genéricos para scripts comunes ----------
-- Muertes (QBCore / ESX / estándar)
RegisterNetEvent('baseevents:onPlayerDied', function(killerType, coords)
    local src = source
    Logs.Add({ category = 'kill', msg = ('Muerte (tipo %s)'):format(killerType or '?'), player = src })
end)
RegisterNetEvent('baseevents:onPlayerKilled', function(killerId, data)
    local src = source
    Logs.Add({ category = 'kill', msg = ('Asesinado por %s con %s'):format(killerId or '?', (data and data.weaponHash) or '?'), player = src })
end)
RegisterNetEvent('hospital:server:SetDeathStatus', function(isDead)
    if isDead then
        Logs.Add({ category = 'kill', msg = 'Entra en estado muerto', player = source })
    end
end)
AddEventHandler('playerDropped', function(reason)
    Logs.Add({ category = 'connect', msg = ('Desconexión: %s'):format(reason or ''), player = source })
end)
AddEventHandler('playerJoining', function()
    Logs.Add({ category = 'connect', msg = 'Conexión al servidor', player = source })
end)
