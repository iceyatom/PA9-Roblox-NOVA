-- Season 1 has no calendar cutoff. Retire it with the season update.
local Pass={Active=true,Season=1,TokenProductId=3747901787,Price=299,Tiers=30,PageSize=5,XPPerTier=1000}
Pass.Id="season"..Pass.Season
Pass.Name="Season "..Pass.Season
Pass.XPField=Pass.Id.."XP"
Pass.BonusField=Pass.Id.."Bonus"

function Pass.tier(xp)
    return math.clamp(math.floor(xp/Pass.XPPerTier),0,Pass.Tiers)
end

function Pass.reward(tier,premium)
    if type(tier)~="number" or tier%1~=0 or tier<1 or tier>Pass.Tiers then return nil end
    if tier==Pass.Tiers then return {id="crate_mystic",quantity=premium and 3 or 1} end
    if premium then
        if tier%5==0 then return {id="crate_mystic",quantity=1} end
        return {id="crate_season1",quantity=5}
    end
    if tier%5==0 then return {id="crate_season1",quantity=10} end
    if tier%5==2 or tier%5==4 then return {id="token_xp_15",quantity=1} end
    return {id="xp",quantity=100+50*math.floor(tier/5)+(tier%5==3 and 50 or 0)}
end

-- Each track claims in order, so two counters cover all 60 rewards.
function Pass.validate(raw)
    if raw==nil then return {free=0,premium=0,unlocked=false} end
    if type(raw)~="table" then return nil end
    for _,track in {"free","premium"} do
        local n=raw[track]
        if type(n)~="number" or n%1~=0 or n<0 or n>Pass.Tiers then return nil end
    end
    if raw.unlocked~=nil and type(raw.unlocked)~="boolean" then return nil end
    return {free=raw.free,premium=raw.premium,unlocked=raw.unlocked==true}
end

function Pass.bonusThrough(tier)
    local xp=0
    for n=1,tier do
        local reward=Pass.reward(n,false)
        if reward.id=="xp" then xp+=reward.quantity end
    end
    return xp
end

function Pass.available(state,tier,owned)
    return math.max(0,tier-state.free)+(owned and math.max(0,tier-state.premium) or 0)
end

return table.freeze(Pass)
