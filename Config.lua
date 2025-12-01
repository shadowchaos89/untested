-- Config for bodycam resource

Config = {}

-- Chance per minute for bodycam to take damage while on (0-100)
Config.DamageChancePerMinute = 5
-- Damage amount per tick (0-100)
Config.DamagePerTick = 1
-- Tick interval in ms for damage checks
Config.DamageTickInterval = 60000 -- 1 minute
-- Minimum serial length
Config.SerialLength = 8
-- Database persistence is out of scope; server keeps in-memory mapping by default
-- You can extend server.lua to save to your DB

-- QBCore export
Config.QBCoreExport = 'qb-core'