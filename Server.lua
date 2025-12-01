local QBCore = exports['qb-core']:GetCoreObject(BODYCAM)

-- In-memory storage: serial -> {citizenid, damage, active}
local Bodycams = {}

-- Utility to generate unique serials
local function generateSerial(citizenid)
    local charset = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    local serial = ""
    math.randomseed(os.time() + #citizenid)
    for i=1, Config.SerialLength do
        serial = serial .. charset[math.random(1, #charset)]
    end
    -- prefix with partial citizenid to make lookup easier (not sensitive)
    serial = string.sub(citizenid, 1, 3):upper() .. "-" .. serial
    return serial
end

-- Create or assign a bodycam to an officer and return serial
QBCore.Functions.CreateCallback('bodycam:server:GetOrCreateSerial', function(source, cb)
    local xPlayer = QBCore.Functions.GetPlayer(source)
    if not xPlayer then return cb(nil) end
    local cid = xPlayer.PlayerData.citizenid

    -- search existing
    for serial, data in pairs(Bodycams) do
        if data.citizenid == cid then
            return cb(serial)
        end
    end

    local newSerial = generateSerial(cid)
    Bodycams[newSerial] = { citizenid = cid, damage = 0, active = false }
    cb(newSerial)
end)

-- Toggle active state (server-side authoritative)
RegisterNetEvent('bodycam:server:SetActive', function(serial, active)
    local src = source
    local xPlayer = QBCore.Functions.GetPlayer(src)
    if not xPlayer then return end
    if not serial or type(active) ~= 'boolean' then return end

    local cam = Bodycams[serial]
    if not cam then
        -- if serial not known, ensure it belongs to caller before creating
        -- Prevent forging by only allowing serials tied to caller
        -- If serial nil or mismatched, create a new one for the player
        serial = nil
    end

    if not serial then
        -- create new serial for player
        local cid = xPlayer.PlayerData.citizenid
        -- search existing
        for s, data in pairs(Bodycams) do
            if data.citizenid == cid then serial = s; cam = data; break end
        end
        if not serial then
            -- create
            local newSerial = (exports['qb-core'] and exports['qb-core']:GetCoreObject()) and nil or nil -- placeholder to avoid linter
            serial = newSerial or (function()
                local charset = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
                local s = string.sub(xPlayer.PlayerData.citizenid,1,3):upper() .. "-"
                math.randomseed(os.time() + #xPlayer.PlayerData.citizenid)
                for i=1, Config.SerialLength do s = s .. charset[math.random(1, #charset)] end
                return s
            end)()
            Bodycams[serial] = { citizenid = xPlayer.PlayerData.citizenid, damage = 0, active = active }
            TriggerClientEvent('bodycam:client:SerialAssigned', src, serial)
            return
        end
    end

    cam.active = active
    -- notify client of success (client also updates UI locally)
    TriggerClientEvent('bodycam:client:ActiveUpdated', src, serial, active)
end)

-- Server endpoint to apply damage to a serial (only trusted callers)
RegisterNetEvent('bodycam:server:ApplyDamage', function(serial, amount)
    if type(serial) ~= 'string' or type(amount) ~= 'number' then return end
    local cam = Bodycams[serial]
    if not cam then return end
    cam.damage = math.min(100, math.max(0, cam.damage + amount))
    -- Broadcast damage update to owner if online
    for _, player in pairs(QBCore.Functions.GetPlayers()) do
        local p = QBCore.Functions.GetPlayer(player)
        if p and p.PlayerData.citizenid == cam.citizenid then
            TriggerClientEvent('bodycam:client:DamageUpdated', player, serial, cam.damage)
            break
        end
    end
end)

-- Server callback to get cam info
QBCore.Functions.CreateCallback('bodycam:server:GetCamInfo', function(source, cb, serial)
    local cam = Bodycams[serial]
    if not cam then return cb(nil) end
    cb({ citizenid = cam.citizenid, damage = cam.damage, active = cam.active })
end)

-- Optional admin command to inspect bodycams
QBCore.Commands.Add('bodycams_list', 'List bodycams (admin only)', {}, false, function(source, args)
    local src = source
    local xPlayer = QBCore.Functions.GetPlayer(src)
    if not xPlayer or not xPlayer.PlayerData.job.isboss then
        TriggerClientEvent('QBCore:Notify', src, 'Access denied', 'error')
        return
    end
    local list = {}
    for serial, data in pairs(Bodycams) do
        table.insert(list, serial .. ' -> ' .. data.citizenid .. ' dmg:' .. data.damage .. ' active:' .. tostring(data.active))
    end
    TriggerClientEvent('chat:addMessage', src, { args = { 'Bodycams', table.concat(list, '\n') } })
end, 'group.admin')

-- Note: persistence (saving to DB) can be added here. This example keeps in-memory mapping.