local equipment = require "equipment"
local equipment_info = require "client/equipment_info"
local stats = require "client/stats"
local metadata = require "client/metadata"
local config = require "config"

local controller = {
    equipment = nil, -- { {itemid, inv_slot }, ... }
    choosen_slot = nil,
    choosen_equipment = nil,
    choosen_character = nil,
    last_action = nil
}


local function load_bg()
    document["background"].src = metadata.background
end

local function click_sound()
    audio.play_sound_2d("ui/button_click", 1, 1, "ui")
end

-- CHARACTERISTICS MENU

-- shows as current/max
local BAR_STATS = {
    hp = "max_hp",
    oxygen = "max_oxygen",
    archium = "max_archium",
    hunger = "max_hunger"
}
local PLAIN_STATS = { "body_level", "absolute_protection" }
local PERCENT_STATS = { "crushing_protection", "slashing_protection", "piercing_protection" }

local animation_data = {
    current_x = -400,
    target_x = nil,
    speed = 20,
    width = 400
}

local function refresh_characteristics()
    for stat, elem in pairs(BAR_STATS) do
        local value = stats.get_stat(stat)
        local max_value = stats.get_stat(elem)
        if value and max_value then
            document[elem].text = string.format("%d/%d", value, max_value)
        end
    end

    for _, stat in ipairs(PLAIN_STATS) do
        local value = stats.get_stat(stat)
        if value then
            document[stat].text = tostring(value)
        end
    end

    for _, stat in ipairs(PERCENT_STATS) do
        local value = stats.get_stat(stat)
        if value then
            document[stat].text = string.format("%d%%", value * 100)
        end
    end
end

function open_characteristics()
    if animation_data.current_x ~= -animation_data.width and animation_data.current_x ~= 0 then
        return
    end
    if animation_data.target_x == 0 and animation_data.current_x == 0 then
        close_characteristics()
        return
    end

    click_sound()

    document["close_c_panel"].visible = true
    start_characteristics_panel_animation(0)
    refresh_characteristics()
end

function close_characteristics()
    if animation_data.current_x ~= 0 then
        return
    end
    click_sound()
    document["close_c_panel"].visible = false
    start_characteristics_panel_animation(-animation_data.width)
end

function hide_characteristics()
    document["c_panel"].pos = {-400, 0}
    document["close_c_panel"].visible = false
    animation_data.target_x = nil
end

function start_characteristics_panel_animation(target_x) -- КОСТЫЛЬ. Потом заменить на :clearInterval()
    if animation_data.target_x == target_x or document["characteristics_animation"].exists then return end

    animation_data.target_x = target_x

    if document["characteristics_animation"].exists then
        document["characteristics_animation"]:destruct()
    end

    document["animation_manager"]:add("<container id='characteristics_animation'></container>")
    document["characteristics_animation"]:setInterval(10, move_characteristics_panel)
end

function move_characteristics_panel()
    if animation_data.current_x < animation_data.target_x then
        animation_data.current_x = math.min(animation_data.current_x + animation_data.speed, animation_data.target_x)
    else
        animation_data.current_x = math.max(animation_data.current_x - animation_data.speed, animation_data.target_x)
    end

    document["c_panel"].pos = {animation_data.current_x, 0}

    if animation_data.current_x == animation_data.target_x then
        document["characteristics_animation"]:destruct()
    end
end

-- EQUIPMENT MENU

function open_equipment_menu(slot)
    click_sound()
    choose_equipment_slot(slot)

    hide_characteristics()

    document["first_menu"].visible = false
    document["equipment_menu"].visible = true
end

function close_equipment_menu()
    click_sound()
    document["equipment_menu"].visible = false
    document["equipment_list"].visible = false
    document["first_menu"].visible = true
end

function choose_equipment_slot(new_slot)
    click_sound()
    if new_slot == controller.choosen_slot then
        open_equipment_list()
        return
    end
    if new_slot ~= nil then
        document[new_slot .. "_info"].color = {100, 100, 100, 100}
    end
    if controller.choosen_slot ~= nil then
        document[controller.choosen_slot .. "_info"].color = {255, 255, 255, 0}
        document[controller.choosen_slot .. "_info"].hoverColor = {100, 100, 100, 100}
    end
    controller.choosen_slot = new_slot
    open_equipment_list()
end

function open_equipment_list()
    document["equipment_list"]:clear()
    document["equipment_list"].visible = true
    show_equipped_item()
    document["choosen_item_info"]:clear()
    controller.choosen_equipment = nil

    controller.equipment = equipment_info.search(player.get_inventory(hud.get_player()), controller.choosen_slot)

    if #controller.equipment == 0 then return end

    local e_cols = math.ceil(#controller.equipment / 5)

    local index = 0
    for col = 0, e_cols - 1 do
        for row = 0, 4 do
            index = index + 1
            if index > #controller.equipment then return end

            document["equipment_list"]:add(gui.template("equipment_cell", {
                x = 3 + row * 111,
                y = 3 + col * 111,
                src = item.icon(controller.equipment[index].itemid) or "blocks:notfound",
                index = index
            }), controller)
        end
    end
end

function show_equipped_item()
    document["equipped_item_info"]:clear()

    local itemid = equipment_info.get_equipped(controller.choosen_slot)

    if itemid == 0 then
        document["equipped_item_info"]:add(gui.template("no_equipment_info"))
        return
    end
    document["equipped_item_info"]:add(gui.template("equipment_info", {
        src = item.icon(itemid),
        absolute_p = equipment_info.get_stat(itemid, "absolute_protection"),
        crushing_p = equipment_info.get_stat(itemid, "crushing_protection") * 100 .. "%",
        slashing_p = equipment_info.get_stat(itemid, "slashing_protection") * 100 .. "%",
        piercing_p = equipment_info.get_stat(itemid, "piercing_protection") * 100 .. "%"
    }))
end

function show_equipped_item_in_main_menu(slot)
    local item_in_slot = equipment_info.get_equipped(slot)
    if item_in_slot ~= 0 then
        document[slot].src = item.icon(item_in_slot)
    else
        document[slot].src = "gui/" .. slot
    end
end

function equipment_button(action)
    click_sound()
    local slot = controller.choosen_slot
    if not slot then return end

    controller.last_action = action

    if action == "equip" then
        local entry = controller.equipment and controller.equipment[controller.choosen_equipment]
        if not entry then return end
        equipment.equip(slot, entry.inv_slot)
    else
        if equipment_info.get_equipped(slot) == 0 then return end
        equipment.unequip(slot)
    end
end

function hide_error_info()
    document["cannot_remove_item"].visible = false
end

function controller:choose_equipment(id)
    document["choosen_item_info"]:clear()
    choose_equipment_xml(id)
    local entry = controller.equipment[id]
    if not entry then return end
    local itemid = entry.itemid
    local slot = controller.choosen_slot

    document["choosen_item_info"]:add(gui.template("choosen_equipment_info", {
        src = item.icon(itemid),
        absolute_p = equipment_info.get_compared_stat(slot, itemid, "absolute_protection"),
        crushing_p = equipment_info.get_compared_stat(slot, itemid, "crushing_protection", true),
        slashing_p = equipment_info.get_compared_stat(slot, itemid, "slashing_protection", true),
        piercing_p = equipment_info.get_compared_stat(slot, itemid, "piercing_protection", true)
    }))
end

function choose_equipment_xml(new_equipment)
    click_sound()
    if new_equipment == controller.choosen_equipment then
        return
    end
    if new_equipment then
        document["equipment_cell_" .. new_equipment].color = {100, 100, 100, 100}
    end
    if controller.choosen_equipment then
        document["equipment_cell_" .. controller.choosen_equipment].color = {255, 255, 255, 0}
        document["equipment_cell_" .. controller.choosen_equipment].hoverColor = {100, 100, 100, 100}
    end
    controller.choosen_equipment = new_equipment
end

-- GLOBALS

local function refresh_equipment()
    for _, slot in ipairs(config.equipment_slots) do
        show_equipped_item_in_main_menu(slot)
    end

    if controller.choosen_slot and document["equipment_menu"].visible then
        open_equipment_list()
    end

    if animation_data.current_x == 0 then
        refresh_characteristics()
    end
end

function on_open()
    controller.choosen_equipment = nil
    controller.choosen_slot = nil
    controller.last_action = nil
    controller.choosen_character = stats.get_stat("choosen_character")

    local data = controller.choosen_character and file.read_combined_object("characters/" .. controller.choosen_character .. ".json")
    document["character_name"].text = gui.str(data and data["full-name"] or "")

    hide_characteristics()
    close_equipment_menu()
    refresh_equipment()

    load_bg()
end

function go_back()
    click_sound()
    hud.close("newgen:player_menu")
    hide_characteristics()
    hud.open_inventory()
end

function open_tree(tree)
    click_sound()
    -- hud.open_permanent("newgen:" .. tree .. "_tree")
end

events.on("newgen:equip_result", function(ok)
    if not ok then
        if controller.last_action == "remove" then
            document["cannot_remove_item"].visible = true
        end
        return
    end
    refresh_equipment()
end)
