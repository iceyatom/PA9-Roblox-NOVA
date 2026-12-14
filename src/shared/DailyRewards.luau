-- Shared schedule and server-clock eligibility. All grants commit with Inventory.
local Pack=require(script.Parent.EventHorizonPack)
local Daily={DaySeconds=86400,Days=30,SeasonName="Season One",PackItems=Pack.ids,PackName=Pack.name}
function Daily.new()
    return {day=0,loggedDays=0,lastLogin=0,lastClaim=0,sequence=0,packEarned=false,packDelivered=false}
end
local function integer(n,max) return type(n)=="number" and n==n and n>=0 and n<=max and n%1==0 end
function Daily.validate(raw)
    if raw==nil then return Daily.new() end
    if type(raw)~="table" or not integer(raw.day,2^52) or not integer(raw.lastClaim,2^52)
        or not integer(raw.sequence,2^52) or type(raw.packEarned)~="boolean" or type(raw.packDelivered)~="boolean"
        or raw.packDelivered and not raw.packEarned then return nil end
    if raw.sequence<raw.day or (raw.sequence==0)~=(raw.lastClaim==0)
        or raw.packEarned and raw.sequence<Daily.Days then return nil end
    local day,loggedDays,lastLogin=raw.day,raw.loggedDays,raw.lastLogin
    if loggedDays==nil and lastLogin==nil then
        if (raw.day==0)~=(raw.sequence==0) or raw.day>=Daily.Days and not raw.packEarned then return nil end
        -- Each legacy receipt represents a different UTC date, even across a reset.
        loggedDays,lastLogin=raw.sequence,raw.lastClaim
        day=raw.packEarned and loggedDays or math.min(loggedDays,Daily.Days-1)
    end
    if not integer(loggedDays,2^52) or not integer(lastLogin,2^52) or day>loggedDays
        or (loggedDays==0)~=(lastLogin==0) or (day>=Daily.Days)~=raw.packEarned
        or (day==0)~=(raw.sequence==0) then return nil end
    return {day=day,loggedDays=loggedDays,lastLogin=lastLogin,lastClaim=raw.lastClaim,
        sequence=raw.sequence,packEarned=raw.packEarned,packDelivered=raw.packDelivered}
end
function Daily.reward(day)
    if not integer(day,2^52) or day<1 then return nil end
    if day==30 then return {day=day,kind="pack",quantity=1} end
    if day>=28 then return {day=day,kind="crates",id="crate_season1",quantity=10} end
    local week=math.floor((day-1)/7)+1
    local weekday=(day-1)%7+1
    if weekday==1 or weekday==4 or weekday==7 then
        return {day=day,kind="crates",id="crate_season1",quantity=2^(week-1)}
    end
    local kind=(weekday==2 or weekday==5) and "xp" or "crate"
    local minutes=({15,30,60,60})[week]
    return {day=day,kind=kind,id=("token_%s_%d"):format(kind,minutes),minutes=minutes,
        quantity=(weekday==6 and 2 or 1)*(week==4 and 2 or 1)}
end
function Daily.title(reward)
    if reward.kind=="pack" then return Daily.PackName.." pack" end
    if reward.kind=="crates" then return ("%d crate%s"):format(reward.quantity,reward.quantity==1 and "" or "s") end
    return ("%d \u{00D7} %d min\n2\u{00D7} %s"):format(reward.quantity,reward.minutes,reward.kind=="xp" and "XP" or "Crates")
end
function Daily.canRecordLogin(state,now)
    return integer(now,2^52) and now>0 and state.loggedDays<2^52
        and (state.lastLogin==0 or math.floor(now/Daily.DaySeconds)>math.floor(state.lastLogin/Daily.DaySeconds))
end
function Daily.recordLogin(state,now)
    if not Daily.canRecordLogin(state,now) then return false end
    state.loggedDays+=1
    state.lastLogin=now
    return true
end
function Daily.status(data)
    local state=data.daily or Daily.new()
    return {day=state.day+1,loggedDays=state.loggedDays,claimable=state.day<state.loggedDays,sequence=state.sequence,
        unlockAt=state.lastLogin==0 and 0 or (math.floor(state.lastLogin/Daily.DaySeconds)+1)*Daily.DaySeconds}
end
return Daily
