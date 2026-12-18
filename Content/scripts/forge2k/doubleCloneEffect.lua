local Base = require("spells/unitEffect")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
local GUARD = "forge2k.doubleCloneGuard"
local ORIGIN = "forge2k.doubleCloneOrigin"

function Script:isReceptive(mechanics, unit)
    return unit:getCreature():getLevel() <= self.maxTier and Base.isReceptive(self, mechanics, unit)
end

function Script:isValidTarget(mechanics, unit)
    if not unit:isValidTarget(false) or unit:isClone() or unit:hasClone() then return false end
    local id = unit:unitID()
    local copies = mechanics:getBattle():getUnitsIf(function(u)
        return u:isAlive() and u:isClone() and u:getBonuses({type = "NONE"}):filter(function(b)
            return b:getStacking() == ORIGIN and b:getVal() == id
        end):size() > 0
    end)
    return #copies == 0
end

function Script:apply(mechanics, server, target)
    local battle = mechanics:getBattle()
    for _, dest in ipairs(target) do
        local unit = dest.unit
        if unit and self:isValidTarget(mechanics, unit) and self:isReceptive(mechanics, unit) then
            local first = nil
            for i = 1, 2 do
                local hex = battle:getAvailableHex(unit:getCreature(), mechanics:getCasterSide(), unit:getPosition())
                if not hex:isValid() then break end
                local clone = server:addUnit(battle, {
                    count = unit:getCount(), type = unit:getCreature(), side = mechanics:getCasterSide(),
                    position = hex, summoned = true
                })
                if not clone then break end
                local state = clone:copy()
                state:setCloned(true)
                server:changeUnit(battle, state)
                -- The engine checks specifically for core:clone, not the casting spell ID.
                -- Keep this sentinel alive one extra round so our guard removes the unit
                -- through removeUnit before native expiry can leave a stale cloneID.
                server:addUnitBonus(battle, clone, {
                    type = "NONE", sourceType = "SPELL_EFFECT", sourceID = "core:clone",
                    duration = "N_TURNS", turns = math.max(1, mechanics:getEffectDuration()) + 1, hidden = true
                }, true)
                server:addUnitBonus(battle, clone, {
                    type = "NONE", sourceType = "SPELL_EFFECT", sourceID = mechanics:getSpell():getJsonKey(),
                    sourceSecondaryID = mechanics:getEffectLevel(), duration = "N_TURNS",
                    turns = math.max(1, mechanics:getEffectDuration())
                }, true)
                server:addUnitBonus(battle, clone, {
                    type = "NONE", sourceType = "OTHER", duration = "ONE_BATTLE",
                    val = unit:unitID(), stacking = ORIGIN, hidden = true
                }, true)
                if not first then first = clone end
            end
            if first then
                local state = unit:copy()
                state:setClone(first)
                server:changeUnit(battle, state)
                if unit:getBonuses({type = "BATTLE_EVENT_TRIGGER"}):filter(function(b)
                    return b:getStacking() == GUARD
                end):size() == 0 then
                    server:addBattleBonus(battle, {
                        type = "BATTLE_EVENT_TRIGGER", subtype = "forge2k:doubleCloneGuard",
                        sourceType = "OTHER", duration = "ONE_BATTLE", val = 1,
                        hidden = true, stacking = GUARD
                    })
                end
            end
        end
    end
end

function Script:describeTargetStep(mechanics, partialTarget, hoveredHex) return nil end
return Script
