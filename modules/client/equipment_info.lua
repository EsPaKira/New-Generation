local stats = require "client/stats"

local module = {}


local function equipment_data(itemid)
    if not itemid or itemid == 0 then return nil end
    local props = item.properties[itemid]
    return props and props["newgen:equipment"] or nil
end

function module.get_equipped(slot)
    local name = stats.get_stat("equip_" .. slot)
    if not name or name == "" then return 0 end

    local itemid = item.index(name)
    return itemid or 0
end

function module.get_stat(itemid, stat)
    local data = equipment_data(itemid)
    return data and data.protections and data.protections[stat] or 0
end

function module.get_compared_stat(slot, itemid, stat, is_percent)
    local value = module.get_stat(itemid, stat)
    local equipped_value = module.get_stat(module.get_equipped(slot), stat)
    local color = ""

    if value > equipped_value then
        color = "[#0ee60e]"
    elseif value < equipped_value then
        color = "[#e60e0e]"
    end

    if is_percent then
        value = value * 100 .. "%"
    end

    return color .. value
end

function module.search(invid, slot)
    local found = {}
    for inv_slot = 0, inventory.size(invid) - 1 do
        local itemid = inventory.get(invid, inv_slot)
        local data = equipment_data(itemid)
        if data and data.slot == slot then
            table.insert(found, { itemid = itemid, inv_slot = inv_slot })
        end
    end
    return found
end

return module
