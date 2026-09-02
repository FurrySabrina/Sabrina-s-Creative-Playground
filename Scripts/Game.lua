dofile("$SURVIVAL_DATA/Scripts/util.lua")
dofile("$CONTENT_DATA/Scripts/Managers/CommandManager.lua")
dofile("$CONTENT_DATA/Scripts/Managers/CloudManager.lua")
---@class GameClass
---@field sv table
---@field cl table
Game = class(nil)

--------------------------------------------------------------------------------------------------

function Game.server_onCreate(self)
    print("Game.server_onCreate")
    self.sv = {}
    self.sv.saved = self.storage:load()
    if self.sv.saved == nil then
        self.sv.saved = {}
        self.sv.saved.world = sm.world.createWorld("$CONTENT_DATA/Scripts/Worlds/Procedural.lua", "World")
        self.storage:save(self.sv.saved)
    end

end

function Game.server_onPlayerJoined(self, player, isNewPlayer)
    print("Game.server_onPlayerJoined")
    if isNewPlayer then
        if not sm.exists(self.sv.saved.world) then
            sm.world.loadWorld(self.sv.saved.world)
        end
        self.sv.saved.world:loadCell(0, 0, player, "sv_createPlayerCharacter")
    end
end

function Game.sv_createPlayerCharacter(self, world, x, y, player, params)
    local character = sm.character.createCharacter(player, world, sm.vec3.new(0, 0, 5), 0, 0)
    player:setCharacter(character)
end

function Game.client_onCreate(self)
    sm.game.setTimeOfDay(0.75)
    CommandManager.registerCommands()
end

--------------------------------------------------------------------------------------------------

function Game.client_onCallerCommand(self, params)
    CommandManager.client_onCallerCommand(self, params)
end

function Game.client_onChatCommand(self, data)
    CommandManager.client_onChatCommand(self, data.params, data.player)
end

function Game.server_onChatCommand(self, params, player)
    CommandManager.server_onChatCommand(self, params, player)
end
