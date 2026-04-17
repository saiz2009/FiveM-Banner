-- ============================================================
-- AS_admin - Spectate
-- ============================================================

local spectating = false
local targetServerId = nil
local lastCoords = nil

local function stopSpectate()
    if not spectating then return end
    spectating = false
    local ped = PlayerPedId()
    NetworkSetInSpectatorMode(false, ped)
    SetEntityVisible(ped, true, false)
    NetworkSetEntityInvisibleToNetwork(ped, false)
    if lastCoords then
        SetEntityCoords(ped, lastCoords.x, lastCoords.y, lastCoords.z, false, false, false, true)
    end
    targetServerId = nil

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName('Spectate detenido')
    EndTextCommandThefeedPostTicker(false, false)
end

RegisterNetEvent('AS_admin:spectate', function(srvId)
    srvId = tonumber(srvId)
    if not srvId or srvId <= 0 then stopSpectate(); return end

    if spectating and targetServerId == srvId then
        stopSpectate(); return
    end

    local targetPlayer = GetPlayerFromServerId(srvId)
    if targetPlayer == -1 then
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName('Jugador fuera de rango. Acercándose...')
        EndTextCommandThefeedPostTicker(false, false)

        local ped = PlayerPedId()
        lastCoords = GetEntityCoords(ped)
        SetEntityVisible(ped, false, false)
        NetworkSetEntityInvisibleToNetwork(ped, true)
        SetEntityCoords(ped, lastCoords.x, lastCoords.y, lastCoords.z + 300.0, false, false, false, true)
        Wait(1500)
        targetPlayer = GetPlayerFromServerId(srvId)
    end

    if targetPlayer == -1 then
        SetEntityVisible(PlayerPedId(), true, false)
        NetworkSetEntityInvisibleToNetwork(PlayerPedId(), false)
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName('No se pudo localizar al jugador.')
        EndTextCommandThefeedPostTicker(false, false)
        return
    end

    local ped = PlayerPedId()
    if not lastCoords then lastCoords = GetEntityCoords(ped) end

    spectating = true
    targetServerId = srvId
    SetEntityVisible(ped, false, false)
    NetworkSetEntityInvisibleToNetwork(ped, true)
    NetworkSetInSpectatorMode(true, GetPlayerPed(targetPlayer))

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(('Spectate activado sobre ID %s'):format(srvId))
    EndTextCommandThefeedPostTicker(false, false)
end)

-- Tecla para salir del spectate con "Backspace" / ESC-like
CreateThread(function()
    while true do
        if spectating then
            if IsControlJustPressed(0, 177) then -- BACKSPACE
                stopSpectate()
            end
        end
        Wait(0)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        stopSpectate()
    end
end)
