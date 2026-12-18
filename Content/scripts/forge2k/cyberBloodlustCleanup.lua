local Base = require("combat/combatScript")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

-- Invoked only while the temporary spell effect is present. Restrict cleanup
-- to this spell's own bonuses; never remove unrelated attack modifiers.
function Script:onActionFinished(server, battle, unit, other, payload)
    local bonuses = unit:getBonuses({}):filter(function(bonus)
        return bonus:getSource() == ENUM.BonusSource.spellEffect
            and bonus:getSourceID() == "forge2k:cyberBloodlust"
    end)
    if bonuses:size() > 0 then
        server:removeUnitBonuses(battle, unit, bonuses)
    end
end

return Script
