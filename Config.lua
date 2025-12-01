-- Config for bodycam resource

Config = {}
-- Jobs allowed to use bodycams (map of allowed job names -> true)
Config.AllowedJobs = {
['police'] = true,
['sasp'] = true,

  -- Optional: allow a set of job grades too (nil to ignore)
Config.AllowedGrades = {
police = { 0, 1, 2, 3, 4 }, -- allow all in this example

    -- Required item name in inventory to toggle bodycam
Config.RequiredItem = 'bodycam'
    
-- Damage settings (server authoritative)
Config.DamageTickInterval = 60 * 1000 -- 60 seconds
Config.DamageChancePerTick = 10 -- percent chance each tick per active cam
Config.DamagePerTick = 1 -- damage added per tick

    -- Minimum serial length
Config.SerialLength = 8
-- Database persistence is out of scope; server keeps in-memory mapping by default
-- You can extend server.lua to save to your DB

-- QBCore export
Config.QBCoreExport = 'qb-core'
