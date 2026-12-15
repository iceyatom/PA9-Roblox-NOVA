-- Single cross-server record. Only undelivered grants outlive a run, never its code.
local Ledger={Owner=432115180}
local function whole(n,max)
    return type(n)=="number" and n>=1 and n<=max and n%1==0
end
function Ledger.new()
    return {nextPreset=1,sequence=0,serial=0,pending={},presets={
        {id=1,reward="crate_stream",amount=5,limit=25,minutes=30},
    }}
end
function Ledger.expire(state,now)
    local changed=false
    for _,p in state.presets do
        if p.run and now>=p.run.ends then p.run=nil;changed=true end
    end
    return changed
end
function Ledger.view(state,now)
    local result={}
    for _,p in state.presets do
        local row=table.clone(p)
        local r=p.run
        row.run=nil
        if r and r.ends>now then
            row.run={code=r.code,ends=r.ends,paused=r.paused,count=r.count,limit=r.limit}
        end
        table.insert(result,row)
    end
    return result
end
local function find(state,id)
    for i,p in state.presets do if p.id==id then return p,i end end
end
local function valid(input)
    local max=({crate_stream=100,shards=10000})[input.reward]
    return max and whole(input.amount,max) and whole(input.limit,500) and whole(input.minutes,10080)
end
-- Monotonic suffix prevents a retired code ever being issued again.
local function generate(serial,entropy)
    local alphabet="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    local result=""
    for i=1,6 do
        local index=tonumber(entropy:sub(i*2-1,i*2),16)%32+1
        result..=alphabet:sub(index,index)
    end
    repeat
        local index=serial%32+1
        result..=alphabet:sub(index,index)
        serial=math.floor(serial/32)
    until serial==0
    return result
end
function Ledger.manage(state,userId,action,input,now,entropy)
    if userId~=Ledger.Owner then return false,"Access denied." end
    Ledger.expire(state,now)
    local p,index=find(state,input.id)
    if action=="save" or action=="launch" then
        if not valid(input) then return false,"Use positive whole numbers within the limits above." end
        if input.id==0 then
            if #state.presets>=12 then return false,"Remove an unused preset first (12 maximum)." end
            state.nextPreset+=1
            p={id=state.nextPreset}
            table.insert(state.presets,p)
        elseif not p or p.run then return false,"Refresh before editing this preset." end
        p.reward=input.reward;p.amount=input.amount;p.minutes=input.minutes;p.limit=input.limit
        if action=="save" then return true,"Preset saved.",p.id end
        state.serial+=1
        p.run={code=generate(state.serial,entropy),ends=now+60*p.minutes,limit=p.limit,count=0,claimed={},paused=false}
        return true,"Code is live.",p.id
    end
    if not p then return false,"Preset unavailable." end
    if action=="delete" and not p.run then
        table.remove(state.presets,index)
        return true,"Preset deleted."
    end
    local run=p.run
    if not run or run.code~=input.code then return false,"This code has ended." end
    if action=="end" then p.run=nil;return true,"Code ended. Preset saved."
    elseif action=="pause" or action=="resume" then
        run.paused=action=="pause"
        return true,run.paused and "Claims paused. Timer continues." or "Claims resumed."
    elseif action=="extend" and whole(input.minutes,10080) and run.ends+60*input.minutes<=now+604800 then
        run.ends+=60*input.minutes
        return true,"Expiration extended."
    elseif action=="limit" and whole(input.limit,500) and input.limit>run.count then
        run.limit=input.limit
        return true,"Limit updated for this code only."
    end
    return false,"Check the limit or duration. Max 500 players and 7 days."
end
function Ledger.lookup(state,uid,code,now)
    if state.pending[uid] then return nil,"A previous reward is saving." end
    for _,p in state.presets do
        local r=p.run
        if r and r.ends>now and r.code==code then
            if r.claimed[uid] then return nil,"You already redeemed this code." end
            if r.paused then return nil,"This code is paused." end
            return p
        end
    end
    return nil,"Code invalid, expired or fully claimed."
end
function Ledger.reserve(state,uid,code,now)
    Ledger.expire(state,now)
    local p,message=Ledger.lookup(state,uid,code,now)
    if not p then return false,message end
    local r=p.run
    r.claimed[uid]=true
    r.count+=1
    state.sequence+=1
    state.pending[uid]={number=state.sequence,reward=p.reward,amount=p.amount}
    if r.count>=r.limit then p.run=nil end
    return true
end
-- Only one unacknowledged delivery per account. The high-water mark and reward
-- share one inventory commit, so retrying an ambiguous save cannot pay twice.
function Ledger.deliver(data,grant)
    if data.promoThrough>=grant.number then return true,nil,true end
    if grant.reward=="crate_stream" then
        local total=(data.owned.crate_stream or 0)+grant.amount
        if total>1000000 then return false,"Open some crates to receive your reward." end
        data.owned.crate_stream=total
    elseif grant.reward=="shards" then
        if data.shards+grant.amount>1000000000 then return false,"Shard balance full." end
        data.shards+=grant.amount
    else return false,"Unknown reward." end
    data.promoThrough=grant.number
    if grant.reward=="crate_stream" then
        return true,{crateId=grant.reward,quantity=grant.amount,owned=data.owned.crate_stream}
    end
    return true
end
function Ledger.ack(state,uid,number)
    if not state.pending[uid] or state.pending[uid].number~=number then return false end
    state.pending[uid]=nil
    return true
end
return Ledger
