-- ============================================================
-- AS_admin - Noclip invisible
-- ============================================================

local noclip = false
local speed = 1.0

RegisterNetEvent('AS_admin:noclip', function(state)
    noclip = state and true or false
end)

local function toggleInvisible(ped, state)
    SetEntityVisible(ped, not state, false)
    SetEntityInvincible(ped, state)
    SetPlayerInvincible(PlayerId(), state)
    SetEntityCollision(ped, not state, not state)
    FreezeEntityPosition(ped, state)
    SetEveryoneIgnorePlayer(PlayerId(), state)
    SetPoliceIgnorePlayer(PlayerId(), state)
    NetworkSetEntityInvisibleToNetwork(ped, state)
end

CreateThread(function()
    while true do
        if noclip then
            local ped = PlayerPedId()
            if not IsEntityVisible(ped) == false then
                -- asegura invisibilidad sostenida
                SetEntityVisible(ped, false, false)
                NetworkSetEntityInvisibleToNetwork(ped, true)
            end
            toggleInvisible(ped, true)

            local dx, dy, dz = 0.0, 0.0, 0.0
            local forward = 0.0
            local strafe = 0.0
            local up = 0.0

            -- Sprint: Shift multiplica velocidad
            local currentSpeed = speed
            if IsControlPressed(0, 21) then currentSpeed = speed * 3.0 end   -- Shift
            if IsControlPressed(0, 36) then currentSpeed = speed * 0.35 end  -- Ctrl

            if IsControlPressed(0, 32) then forward = 1.0 end   -- W
            if IsControlPressed(0, 33) then forward = -1.0 end  -- S
            if IsControlPressed(0, 34) then strafe = -1.0 end   -- A
            if IsControlPressed(0, 35) then strafe = 1.0 end    -- D
            if IsControlPressed(0, 22) then up = 1.0 end        -- Space
            if IsControlPressed(0, 44) then up = -1.0 end       -- Q

            local heading = GetGameplayCamRot(2)
            local rx = math.rad(heading.x)
            local rz = math.rad(heading.z)

            -- Vector forward desde la cámara
            local fx = -math.sin(rz) * math.cos(rx)
            local fy =  math.cos(rz) * math.cos(rx)
            local fz =  math.sin(rx)
            -- Strafe (perpendicular en Z)
            local sx =  math.cos(rz)
            local sy =  math.sin(rz)

            dx = (fx * forward + sx * strafe) * currentSpeed
            dy = (fy * forward + sy * strafe) * currentSpeed
            dz = (fz * forward + up) * currentSpeed

            local coords = GetEntityCoords(ped)
            SetEntityCoordsNoOffset(ped, coords.x + dx, coords.y + dy, coords.z + dz, true, true, true)
            SetEntityHeading(ped, -heading.z)
            SetEntityVelocity(ped, 0.0, 0.0, 0.0)

            Wait(0)
        else
            local ped = PlayerPedId()
            if not IsEntityVisible(ped) then
                toggleInvisible(ped, false)
                SetEntityVisible(ped, true, false)
                NetworkSetEntityInvisibleToNetwork(ped, false)
            end
            Wait(500)
        end
    end
end)
