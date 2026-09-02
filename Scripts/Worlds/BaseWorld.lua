---@class WorldClass
BaseWorld = class(nil)
BaseWorld.cellMinX = -128
BaseWorld.cellMaxX = 127
BaseWorld.cellMinY = -128
BaseWorld.cellMaxY = 127
BaseWorld.horizonWater = true
BaseWorld.worldBorder = true

function BaseWorld.client_onUpdate(self, deltaTime)
    if sm.render.isOutdoor() then
        sm.render.setOutdoorLighting(sm.game.getTimeOfDay())
    end
end
