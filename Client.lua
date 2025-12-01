local QBCore = exports['qb-core']:GetCoreObject()

local BodycamActive = false
local BodycamSerial = nil
local BodycamDamage = 0

-- Request or create serial on resource start
CreateThread(function()
    while not QBCore do Wait(100) end
    QBCore.Functions.TriggerCallback('bodycam:server:GetOrCreateSerial', function(serial)
        BodycamSerial = serial
    end)
end)

-- Toggle bodycam (bind key or use command)
RegisterCommand('bodycam', function(_, args)
    local state = not BodycamActive
    if not BodycamSerial then
        QBCore.Functions.TriggerCallback('bodycam:server:GetOrCreateSerial', function(serial)
            BodycamSerial = serial
            TriggerServerEvent('bodycam:server:SetActive', BodycamSerial, state)
            BodycamActive = state
            SendNUIMessage({ action = 'active', active = BodycamActive, serial = BodycamSerial, damage = BodycamDamage })
        end)
        return
    end
    TriggerServerEvent('bodycam:server:SetActive', BodycamSerial, state)
    BodycamActive = state
    SendNUIMessage({ action = 'active', active = BodycamActive, serial = BodycamSerial, damage = BodycamDamage })
end)

-- Receive active confirmation
RegisterNetEvent('bodycam:client:ActiveUpdated', function(serial, active)
    if serial and serial == BodycamSerial then
        BodycamActive = active
        SendNUIMessage({ action = 'active', active = BodycamActive, serial = BodycamSerial, damage = BodycamDamage })
        QBCore.Functions.Notify('Bodycam ' .. (active and 'activated' or 'deactivated'), 'success')
    end
end)

RegisterNetEvent('bodycam:client:SerialAssigned', function(serial)
    BodycamSerial = serial
    QBCore.Functions.Notify('Bodycam serial assigned: ' .. serial, 'primary')
end)

RegisterNetEvent('bodycam:client:DamageUpdated', function(serial, damage)
    if serial == BodycamSerial then
        BodycamDamage = damage
        SendNUIMessage({ action = 'damage', damage = BodycamDamage })
    end
end)

-- Periodic damage when bodycam is active
CreateThread(function()
    while true do
        Wait(Config.DamageTickInterval)
        if BodycamActive and BodycamSerial then
            -- chance to take damage
            local chance = math.random(1,100)
            if chance <= Config.DamageChancePerMinute then
                BodycamDamage = math.min(100, BodycamDamage + Config.DamagePerTick)
                -- notify server of damage (server is authoritative)
                TriggerServerEvent('bodycam:server:ApplyDamage', BodycamSerial, Config.DamagePerTick)
            end
        end
    end
end)

-- Simple NUI-less HUD: draw text on screen
CreateThread(function()
    while true do
        Wait(0)
        if BodycamSerial then
            local x = 0.015
            local y = 0.78
            SetTextFont(0)
            SetTextProportional(1)
            SetTextScale(0.35, 0.35)
            SetTextColour(255, 255, 255, 200)
            SetTextDropshadow(0, 0, 0, 0, 255)
            SetTextEdge(1, 0, 0, 0, 255)
            SetTextOutline()
            BeginTextCommandDisplayText('STRING')
            if BodycamActive then
                AddTextComponentSubstringPlayerName(('BODYCAM [%s] | Damage: %d%%'):format(BodycamSerial, BodycamDamage))
            else
                AddTextComponentSubstringPlayerName(('BODYCAM OFF | Serial: %s'):format(BodycamSerial))
            end
            EndTextCommandDisplayText(x, y)
        end
    end
end)

-- Optional: expose a function to get cam info
exports('GetBodycamInfo', function()
    return { serial = BodycamSerial, active = BodycamActive, damage = BodycamDamage }
end)

-- Cleanup on resource stop
AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if BodycamActive and BodycamSerial then
        TriggerServerEvent('bodycam:server:SetActive', BodycamSerial, false)
    end
end)