local Base = require("spells/unitEffect")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

-- Keep the existing spell target condition and passive cast. Only the recipient
-- of the transient attack bonus changes: never use the victim as a propagator.
function Script:apply(mechanics, server, target)
    local caster = mechanics:getUnitCaster()
    if not caster or not caster:isAlive() then return end

    for _, dest in ipairs(target) do
        local victim = dest.unit
        if victim and victim:isAlive() and self:isReceptive(mechanics, victim) then
            local battle = mechanics:getBattle()
            local spell = mechanics:getSpell():getJsonKey()
            local level = mechanics:getEffectLevel()
            server:addUnitBonus(battle, caster, {
                type = "PRIMARY_SKILL",
                subtype = "attack",
                val = self.attackBonus or 10,
                duration = "UNTIL_ATTACK",
                sourceType = "SPELL_EFFECT",
                sourceID = spell,
                sourceSecondaryID = level
            }, false)
            -- Normal attacks remove both bonuses in the attack packet. If a
            -- pre-attack reaction cancels the strike, clean up at action end.
            server:addUnitBonus(battle, caster, {
                type = "BATTLE_EVENT_TRIGGER",
                subtype = "forge2k:cyberBloodlustCleanup",
                val = 1,
                hidden = true,
                duration = "UNTIL_ATTACK",
                sourceType = "SPELL_EFFECT",
                sourceID = spell,
                sourceSecondaryID = level
            }, false)
            return
        end
    end
end

function Script:describeTargetStep(mechanics, partialTarget, hoveredHex)
    return nil
end

return Script
