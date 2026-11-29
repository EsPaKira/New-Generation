local m = _G["$Multiplayer"]
local api = require(string.format("%s:api/%s/api", m.pack_id, m.api_references.Neutron[2]))[m.side]
local config = require "config"
local metadata = require "server/metadata"
local server_stats = require "server/stats"

local SLOTS = {}
local PROTECTION_STATS = {}

local module = {}


for _, slot in pairs(config.equipment_slots) do
    SLOTS[slot] = true
end

for stat in pairs(config.stats) do
    if stat:match("_protection$") then
        table.insert(PROTECTION_STATS, stat)
    end
end

local function can_change(pid)
    local replica = server_stats.get(pid)
    return replica ~= nil and not replica.is_dead
end

local function get_character(pid)
    local identity = api.sandbox.players.get_by_pid(pid).identity
    local record = metadata.data.players[identity]
    if not record or not record.choosen_character then return nil end

    local character = record.characters[record.choosen_character]
    if not character then return nil end

    character.equipment = character.equipment or {}
    return character, record.choosen_character
end

local function equipment_data(itemid)
    local props = item.properties[itemid]
    return props and props["newgen:equipment"] or nil
end

local function safe_index(name)
    local ok, itemid = pcall(item.index, name)
    if ok and itemid and itemid ~= 0 then return itemid end
    return nil
end

local function push_equipment(pid, character)
    local replica = server_stats.get(pid)
    if not replica then return end

    for _, slot in pairs(config.equipment_slots) do
        replica["equip_" .. slot] = character.equipment[slot] or ""
    end
end

function module.equip(pid, slot, inv_slot)
    if not SLOTS[slot] or not can_change(pid) then return false end

    local character, character_id = get_character(pid)
    if not character then return false end

    local invid = player.get_inventory(pid)
    if inv_slot < 0 or inv_slot >= inventory.size then return false end

    local itemid, count = inventory.get(invid, inv_slot)
    local info = itemid ~= 0 and equipment_data(itemid)
    if not info or info.slot ~= slot or count ~= 1 then return false end

    local old_name = character.equipment[slot]
    local old_id = old_name and safe_index(old_name)
    if old_id then
        inventory.set(invid, inv_slot, old_id, 1)
    else
        inventory.set(invid, inv_slot, 0, 0)
    end

    character.equipment[slot] = item.name(itemid)
    push_equipment(pid, character)
    return true
end

function module.unequip(pid, slot)
    if not SLOTS[slot] or not can_change(pid) then return false end

    local character, character_id = get_character(pid)
    if not character then return false end

    local name = character.equipment[slot]
    if not name then return false end

    local itemid = safe_index(name)
    if itemid then
        local invid = player.get_inventory(pid)
        local free = inventory.find_by_item(invod, 0)
        if not free then return false end

        inventory.set(invid, free, itemid, 1)
    end

    character.equipment[slot] = nil
    push_equipment(pid, character)
    return true
end

function module.load(pid)
    local character, character_id = get_character(pid)
    if not character then return end

    push_equipment(pid, character)
end

return module
