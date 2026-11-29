local m = _G["$Multiplayer"]
local api = require(string.format("%s:api/%s/api", m.pack_id, m.api_references.Neutron[2]))[m.side]
local Message = api.messages

local EquipRequest = Message.new("newgen", "equip", { slot = "string", inv_slot = "uint8" })
local UnequipRequest = Message.new("newgen", "unequip", { slot = "string" })
local EquipResult = Message.new("newgen", "equip_result", { ok = "boolean" })

local module = {}


if m.side == "server" then
    local server_equipment = require "server/equipment"

    EquipRequest:on(function(client, data)
        local ok = server_equipment.equip(client.player.pid, data.slot, data.inv_slot)
        EquipResult:tell(client, { ok = ok })
    end)

    UnequipRequest:on(function(client, data)
        local ok = server_equipment.unequip(client.player.pid, data.slot, data.inv_slot)
        EquipResult:tell(client, { ok = ok })
    end)
else
    function module.equip(slot, inv_slot)
        EquipRequest:send({ slot = slot, inv_slot = inv_slot })
    end

    function module.unequip(slot)
        UnequipRequest:send({ slot = slot })
    end

    EquipRequest:on(function(data)
        events.emit("newgen:equip_result", data.ok)
    end)
end

return module
