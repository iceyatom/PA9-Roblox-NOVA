-- Shared rank rules. Only the server changes a player's progression.
local Pass=require(script.Parent.BattlePass)
local P={MaxPrestige=10,PrestigeLevel=55,MasterLevel=1000,WinXP=300,PlayXP=100}

local function integer(n,min,max)
    return type(n)=="number" and n==n and n>=min and n<=max and n%1==0
end

function P.new()
    return {level=1,prestige=0,master=false,xp=0,totalXP=0,[Pass.XPField]=0,[Pass.BonusField]=0}
end

function P.cost(level)
    -- Master levels keep the level-55 cost instead of growing without bound.
    return 100+25*(math.min(level,P.PrestigeLevel)-1)
end

function P.cap(data) return data.master and P.MasterLevel or P.PrestigeLevel end

function P.validate(data)
    if type(data)~="table" or not integer(data.prestige,0,P.MaxPrestige)
        or type(data.master)~="boolean" or (data.master and data.prestige~=P.MaxPrestige)
        or not integer(data.level,data.master and P.PrestigeLevel or 1,P.cap(data))
        or not integer(data.xp,0,P.cost(data.level)-1)
        or not integer(data.totalXP,0,9007199254740991)
        or (data.level==P.cap(data) and data.xp~=0) then return nil end
    local viewed=data.lastViewedPrestige
    if type(viewed)~="number" or not (viewed>=0 and viewed<=P.MaxPrestige+1) then viewed=nil end
    local clean={level=data.level,prestige=data.prestige,master=data.master,xp=data.xp,totalXP=data.totalXP,lastViewedPrestige=viewed,
        [Pass.XPField]=0,[Pass.BonusField]=0}
    for key,value in data do
        if type(key)=="string" and (key:match("^season%d+XP$") or key:match("^season%d+Bonus$")) then
            if not integer(value,0,9007199254740991) then return nil end
            clean[key]=value
        end
    end
    return clean
end

function P.award(data,amount)
    assert(integer(amount,0,1000000000),"Invalid XP award")
    local before=data.level
    data.totalXP=math.min(9007199254740991,data.totalXP+amount)
    if Pass.Active then data[Pass.XPField]=math.min(9007199254740991,(data[Pass.XPField] or 0)+amount) end
    data.xp+=amount
    while data.level<P.cap(data) and data.xp>=P.cost(data.level) do
        data.xp-=P.cost(data.level)
        data.level+=1
    end
    -- No banked XP bypasses a prestige or the final cap.
    if data.level==P.cap(data) then data.xp=0 end
    return data.level-before
end

-- A committed inventory claim may outlive the server before rank autosaves.
-- Save the cumulative payout alongside XP so rejoining safely finishes delivery.
function P.applyPassBonus(data,freeThrough)
    local total=Pass.bonusThrough(freeThrough)
    if total<=data[Pass.BonusField] then return false end
    P.award(data,total-data[Pass.BonusField])
    data[Pass.BonusField]=total
    return true
end

function P.canPrestige(data) return not data.master and data.level==P.PrestigeLevel end

function P.prestige(data)
    if not P.canPrestige(data) then return false end
    if data.prestige==P.MaxPrestige then
        data.master=true -- Keep level 55; the next earned level is Master 56.
    else
        data.prestige+=1
        data.level=1
    end
    data.xp=0
    return true
end

function P.label(data)
    if not data then return "Loading rank…" end
    if data.master then return ("Prestige Master · Lv. %d"):format(data.level) end
    if data.prestige>0 then return ("Prestige %d · Lv. %d"):format(data.prestige,data.level) end
    return ("Level %d"):format(data.level)
end

return table.freeze(P)
