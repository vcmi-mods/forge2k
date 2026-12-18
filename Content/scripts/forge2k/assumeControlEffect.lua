local Base = require("spells/unitEffect")
local Timed = require("spells/timed")
local Damage = require("spells/damage")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function isPsychic(unit)
    return unit:getCreature():getJsonKey() == "core:psychicElemental"
end

-- Keep the spell's normal targeting, magic immunity and resistance checks.
-- Damage-specific immunities apply only to the damage branch.
function Script:isReceptive(mechanics, unit)
    if isPsychic(unit) then
        return Damage:isReceptive(mechanics, unit)
    end
    return Base.isReceptive(self, mechanics, unit)
end

local function partition(self, mechanics, target)
    local control, damage = {}, {}
    for _, dest in ipairs(target) do
        local unit = dest.unit
        if unit and unit:isAlive() and self:isReceptive(mechanics, unit) then
            local branch = isPsychic(unit) and damage or control
            branch[#branch + 1] = dest
        end
    end
    return control, damage
end

function Script:apply(mechanics, server, target)
    local control, damage = partition(self, mechanics, target)
    if #control > 0 then
        local timed = setmetatable({bonus = self.bonus, cumulative = false}, {__index = Timed})
        timed:apply(mechanics, server, control)
    end
    if #damage > 0 then
        Damage:apply(mechanics, server, damage)
    end
end

function Script:getHealthChange(mechanics, target)
    local _, damage = partition(self, mechanics, target)
    return Damage:getHealthChange(mechanics, damage)
end

function Script:describeTargetStep(mechanics, partialTarget, hoveredHex)
    return nil
end

return Script
