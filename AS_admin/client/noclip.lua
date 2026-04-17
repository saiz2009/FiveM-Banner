-- ============================================================
-- AS_admin - Noclip invisible
-- ============================================================

local noclip = false
local wasInvisible = false
local baseSpeed = 1.0

RegisterNetEvent('AS_admin:noclip', function(state)
    noclip = state and true or false
end)

local function applyInvisible(state)
    local ped = PlayerPedId()
    SetEntityVisible(ped, not state, false)
    SetEntityInvincible(ped, state)
    SetPlayerInvincible(PlayerId(), state)
    SetEntityCollision(ped, not state, not state)
    SetEveryoneIgnorePlayer(PlayerId(), state)
    SetPoliceIgnorePlayer(PlayerId(), state)
    NetworkSetEntityInvisibleToNetwork(ped, state)
    if state then
        -- Congela ligeramente para evitar caídas; luego SetEntityCoordsNoOffset sigue moviendo
        FreezeEntityPosition(ped, false)
    else
        FreezeEntityPosition(ped, false)
    end
end

CreateThread(function()
    while true do
        if noclip then
            local ped = PlayerPedId()
            if not wasInvisible then
                applyInvisible(true)
                wasInvisible = true
            end

            local forward, strafe, up = 0.0, 0.0, 0.0
            local currentSpeed = baseSpeed
            if IsControlPressed(0, 21) then currentSpeed = baseSpeed * 3.0 end   -- Shift (más rápido)
            if IsControlPressed(0, 36) then currentSpeed = baseSpeed * 0.35 end  -- Ctrl (más lento)

            if IsControlPressed(0, 32) then forward = 1.0  end  -- W
            if IsControlPressed(0, 33) then forward = -1.0 end  -- S
            if IsControlPressed(0, 34) then strafe  = -1.0 end  -- A
            if IsControlPressed(0, 35) then strafe  = 1.0  end  -- D
            if IsControlPressed(0, 22) then up      = 1.0  end  -- Space
            if IsControlPressed(0, 44) then up      = -1.0 end  -- Q

            local heading = GetGameplayCamRot(2)
            local rx, rz = math.rad(heading.x), math.rad(heading.z)

            local fx = -math.sin(rz) * math.cos(rx)
            local fy =  math.cos(rz) * math.cos(rx)
            local fz =  math.sin(rx)
            local sx =  math.cos(rz)
            local sy =  math.sin(rz)

            local dx = (fx * forward + sx * strafe) * currentSpeed
            local dy = (fy * forward + sy * strafe) * currentSpeed
            local dz = (fz * forward + up) * currentSpeed

            local coords = GetEntityCoords(ped)
            SetEntityCoordsNoOffset(ped, coords.x + dx, coords.y + dy, coords.z + dz, true, true, true)
            SetEntityHeading(ped, -heading.z)
            SetEntityVelocity(ped, 0.0, 0.0, 0.0)

            -- Desactiva colisiones de cámara por si acaso
            DisableControlAction(0, 30, true); DisableControlAction(0, 31, true) -- movement
            DisableControlAction(0, 59, true); DisableControlAction(0, 60, true) -- vehicle
            Wait(0)
        else
            if wasInvisible then
                applyInvisible(false)
                wasInvisible = false
            end
            Wait(400)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and wasInvisible then
        applyInvisible(false)
    end
end)
