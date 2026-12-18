local Base = require("spells/unitEffect")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

-- A targetable active ability; use the original Disease effect and source ID.
-- No second magic resistance roll, no duplicate spell animation.
function Script:isReceptive(mechanics, unit)
    local disease = LIBRARY:getSpellByName("core:disease")
    return not unit:hasAbsoluteImmunity(disease) and Base.isReceptive(self, mechanics, unit)
end

function Script:apply(mechanics, server, target)
    local caster = mechanics:getUnitCaster()
    if not caster then return end
    local disease = LIBRARY:getSpellByName("core:disease")
    local battle = mechanics:getBattle()
    local units = {}
    for _, dest in ipairs(target) do
        if dest.unit and dest.unit:isAlive() and mechanics:ownerMatches(dest.unit) then units[#units + 1] = dest.unit end
    end
    if #units > 0 then
        server:applySpellEffects(battle, caster, disease, units, 0, mechanics:getEffectDuration(), false)
    end
end

function Script:describeTargetStep(mechanics, partialTarget, hoveredHex)
    return nil
end

return Script
