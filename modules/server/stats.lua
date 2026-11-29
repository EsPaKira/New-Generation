local m = _G["$Multiplayer"]
local api = require(string.format("%s:api/%s/api", m.pack_id, m.api_references.Neutron[2]))[m.side]
local StatsReplication = require "stats_replication"
local metadata = require "server/metadata"
local config = require "config"
local module = {}


local function get_character_stats(character_id)
    local character_data = file.read_combined_object("characters/" .. character_id .. ".json")
    local stats = {}

    for stat, info in pairs(config.stats) do
        stats[stat] = info.default
    end
    for stat, value in pairs(character_data.stats) do
        stats[stat] = value
    end

    return stats
end

local function set_stats(pid, character_id)
    local pentity = entities.get(player.get_entity(pid))
    local stats_component = pentity:get_component("newgen:stats")
    local identity = api.sandbox.players.get_by_pid(pid).identity
    local replica = module.get(pid)

    local record = metadata.data.players[identity]
    if not record then
        record = { characters = {} }
        metadata.data.players[identity] = record
    end

    local character = record.characters[character_id]
    if not character then
        character = { stats = get_character_stats(character_id) }
        record.characters[character_id] = character
    end

    for stat, info in pairs(config.stats) do
        if character.stats[stat] == nil then
            character.stats[stat] = info.default
        end
    end

    for stat, value in pairs(character.stats) do
        replica[stat] = value
        stats_component.set_stat(stat, value, true)
    end

    replica.choosen_character = character_id
    record.choosen_character = character_id

    require("server/equipment").load(pid)
end

function module.add(uid, initial, client)
    return StatsReplication:create_private_replica(uid, initial, client)
end

function module.get(uid)
    return StatsReplication:get_replica(uid)
end


events.on("server:on_player_ready", function(client)
    module.add(client.player.pid, {}, client)
    set_stats(client.player.pid, "player")
end)

return module
