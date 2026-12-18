local Base = require("combat/combatScript")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script
local KEY = "forge2k:safeguardHarness"
local PREFIX = "forge2k.safeguardHarness."
local function hasHarness(town)
    if not town then return false end
    for _, building in ipairs(town:getBuildings()) do
        if building:getJsonKey() == "forge2k:special3" then return true end
    end
    return false
end
function Script:onBattleSetup(server, battle, unit, other, payload)
    if unit:getSide() ~= ENUM.BattleSide.defender then return end
    local town = battle:getDefendedTown()
    if not hasHarness(town) or town:getOwner() ~= unit:getOwner() then return end
    -- The visiting hero defends inside when no garrison hero is assigned.
    if not (town:getGarrisonHero() or town:getVisitingHero()) then return end
    local already = unit:getBonuses({type="PRIMARY_SKILL"}):filter(function(b)
        return b:getStacking() == PREFIX .. "attack"
    end)
    if already:size() > 0 then return end
    local limiter = {type="HAS_ANOTHER_BONUS_LIMITER", bonusType="BATTLE_EVENT_TRIGGER", bonusSubtype=KEY}
    local function grant(kind, sub, key)
        local b = {type=kind, val=self.val, valueType="ADDITIVE_VALUE", duration="ONE_BATTLE",
            sourceType="OTHER", stacking=PREFIX .. key, limiters={limiter}}
        if sub then b.subtype = sub end
        server:addBattleBonus(battle, b)
    end
    grant("PRIMARY_SKILL", "attack", "attack")
    grant("PRIMARY_SKILL", "defence", "defence")
    grant("PRIMARY_SKILL", "spellpower", "spellpower")
    grant("LUCK", nil, "luck")
    grant("CHANGES_SPELL_COST_FOR_ALLY", nil, "cost")
end
return Script
