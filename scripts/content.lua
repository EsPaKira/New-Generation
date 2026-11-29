local m = _G["$Multiplayer"]

function on_scripts_loading()
    require "rules"
    require "breaking_events"
    require "config"
    require "respawn"
    require "equipment"
    require("crafting").load()

    if m.side == "server" then
        require "server/metadata"
        require "server/furnaces"
        require "server/console"
        require "server/stats"
    else
        require "client/metadata"
        require "furnace_sync"
    end
end
