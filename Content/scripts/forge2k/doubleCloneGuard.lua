local Base = require("combat/combatScript")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
local ORIGIN = "forge2k.doubleCloneOrigin"

-- All state resides in the battle bonus tree, not shared Lua globals.
local function originOf(unit)
    local markers = unit:getBonuses({type = "NONE"}):filter(function(b)
        return b:getStacking() == ORIGIN
    end)
    if markers:size() == 0 then return nil end
    return markers:getBonus(1):getVal()
end

local function hasSpellMarker(unit)
    return unit:getBonuses({type = "NONE"}):filter(function(b)
        return b:getSource() == ENUM.BonusSource.spellEffect and b:getSourceID() == "forge2k:specialClone2k"
    end):size() > 0
end

local function reconcile(server, battle, deadOrigin)
    local all = battle:getUnitsIf(function(u) return u:isAlive() end)
    local byID, groups = {}, {}
    for _, u in ipairs(all) do byID[u:unitID()] = u end
    for _, clone in ipairs(all) do
        if clone:isClone() then
            local origin = originOf(clone)
            if origin ~= nil then
                if origin == deadOrigin or not byID[origin] or not hasSpellMarker(clone) then
                    server:removeUnit(battle, clone)
                else
                    if not groups[origin] then groups[origin] = {} end
                    table.insert(groups[origin], clone)
                end
            end
        end
    end
    -- If the native representative died, promote the surviving copy. Do not
    -- reattach to an original that has died, including a rebirth in this action.
    for _, u in ipairs(all) do
        local copies = groups[u:unitID()]
        if copies and u:isAlive() and not u:hasClone() then
            for _, clone in ipairs(copies) do
                if clone:isAlive() then
                    local state = u:copy()
                    state:setClone(clone)
                    server:changeUnit(battle, state)
                    break
                end
            end
        end
    end
end

function Script:onDeath(server, battle, unit, other, payload)
    reconcile(server, battle, unit:unitID())
end
function Script:onActionFinished(server, battle, unit, other, payload)
    reconcile(server, battle, nil)
end
function Script:onRoundStart(server, battle, unit, other, payload)
    reconcile(server, battle, nil)
end
function Script:onSpellHit(server, battle, unit, other, payload)
    reconcile(server, battle, nil)
end
return Script
