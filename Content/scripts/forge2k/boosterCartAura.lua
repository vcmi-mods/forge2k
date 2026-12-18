local Base = require("combat/combatScript")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local CART = "forge2k:supplyCart2k"
local GUARD = "forge2k.boosterCartGuard"
local DAMAGE = "forge2k.boosterCartDamage"

local function isCart(unit)
    return unit:getCreature():getJsonKey() == CART
end

local function ownersWithCart(battle)
    local owners = {}
    for _, cart in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and isCart(u) end)) do
        owners[cart:getOwner()] = true
    end
    return owners
end

local function sync(server, battle, unit, owners, value)
    if unit:isGhost() then return end
    local existing = unit:getBonuses({type = "PERCENTAGE_DAMAGE_BOOST"}):filter(function(b)
        return b:getStacking() == DAMAGE
    end)
    local active = unit:isAlive() and unit:isShooter() and owners[unit:getOwner()]
    if active and existing:size() == 0 then
        server:addUnitBonus(battle, unit, {
            type = "PERCENTAGE_DAMAGE_BOOST", subtype = "damageTypeRanged", val = value,
            valueType = "BASE_NUMBER",
            duration = "ONE_BATTLE", sourceType = "CREATURE_ABILITY", sourceID = CART,
            stacking = DAMAGE
        }, true)
    elseif not active and existing:size() > 0 then
        server:removeUnitBonuses(battle, unit, existing)
    end
end

local function syncAll(server, battle, value)
    local owners = ownersWithCart(battle)
    for _, unit in ipairs(battle:getUnitsIf(function(u) return not u:isGhost() end)) do
        sync(server, battle, unit, owners, value)
    end
end

function Script:onBattleSetup(server, battle, unit, other, payload)
    if isCart(unit) and unit:isAlive() then
        if unit:getBonuses({type = "BATTLE_EVENT_TRIGGER"}):filter(function(b)
            return b:getStacking() == GUARD
        end):size() == 0 then
            -- One battle-local guard also covers reinforcements, clones and summoned units.
            server:addBattleBonus(battle, {
                type = "BATTLE_EVENT_TRIGGER", subtype = "forge2k:boosterCartAura",
                sourceType = "OTHER", duration = "ONE_BATTLE", val = self.val,
                stacking = GUARD, hidden = true
            })
        end
        syncAll(server, battle, self.val)
    else
        sync(server, battle, unit, ownersWithCart(battle), self.val)
    end
end

function Script:onBattleStart(server, battle, unit, other, payload)
    sync(server, battle, unit, ownersWithCart(battle), self.val)
end
function Script:onBeforeAttack(server, battle, unit, other, payload)
    sync(server, battle, unit, ownersWithCart(battle), self.val)
end
function Script:onAfterAttacked(server, battle, unit, other, payload)
    if isCart(unit) then syncAll(server, battle, self.val) end
end
function Script:onDeath(server, battle, unit, other, payload)
    if isCart(unit) then syncAll(server, battle, self.val) end
end
function Script:onSpellHit(server, battle, unit, other, payload)
    if isCart(unit) then syncAll(server, battle, self.val)
    else sync(server, battle, unit, ownersWithCart(battle), self.val) end
end
function Script:onActionFinished(server, battle, unit, other, payload)
    if not other or other:unitID() == unit:unitID() or isCart(unit) then
        syncAll(server, battle, self.val)
    else
        sync(server, battle, unit, ownersWithCart(battle), self.val)
    end
end
function Script:onRoundStart(server, battle, unit, other, payload)
    sync(server, battle, unit, ownersWithCart(battle), self.val)
end
return Script
