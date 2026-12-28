-- Pure ownership/equipment/reward transactions. No client-provided rewards or quantities.
local Catalog=require(game.ReplicatedStorage.NOVA.InventoryCatalog)
local Drop=require(script.Parent.CrateDrop)
local Shop=require(script.Parent.ShopCatalog)
local Daily=require(script.Parent.DailyRewards)
local Pass=require(script.Parent.BattlePass)
local Stats=require(script.Parent.Stats)
local Quests=require(script.Parent.Quests)
local SeasonOne=require(script.Parent.SeasonOne)
local PrestigePacks=require(script.Parent.PrestigePacks)
local Inventory={}
function Inventory.redeemPrestige(data,key,progression)
    local pack=PrestigePacks.byKey[key]
    if not pack then return false,"Unknown prestige pack." end
    if not PrestigePacks.reached(progression,pack) then return false,"Reach this prestige to redeem its pack." end
    if PrestigePacks.owned(data.owned,pack) then return true,nil,true end
    for _,item in pack.items do data.owned[item.id]=1 end
    return true
end
local GrantStackLimit=1000000
local function integer(n,max) return type(n)=="number" and n==n and n>=0 and n<=max and n%1==0 end
function Inventory.new()
    return {passes={[Pass.Id]=Pass.validate(nil)},passTokens=0,passReceipts={},paidCrates={},paidTokens={},paidBoostUntil=0,owned={},equipped=table.clone(Catalog.defaults),favorites={},shardSequence=0,shards=0,promoThrough=0,receipts={},receiptOrder={},wins={},openSequence=0,reducedEffects=false,retirementSequence=0,
        musicMuted=false,soundEffectsMuted=false,tutorialEnded=false,tutorialDuelDone=false,crateChance=Drop.BaseChance,dropReceipts={},dropOrder={},boosts={xp=0,crate=0},purchases={},purchaseOrder={},daily=Daily.new(),stats=Stats.new(),quests=Quests.new()}
end
-- Boosts are wall-clock expiry timestamps (os.time); 0 means never purchased.
function Inventory.boostActive(data,kind,now)
    return (data.boosts[kind] or 0)>(now or os.time())
end
function Inventory.owns(data,id)
    local item=Catalog.byId[id]
    return item~=nil and (item.default or (data.owned[id] or 0)>0)
end
function Inventory.tutorialPackOwned(data)
    return PrestigePacks.owned(data.owned,PrestigePacks.list[1])
end
function Inventory.tutorialRewardsDone(data)
    return data.tutorialDuelDone and data.daily.day>0 and Inventory.tutorialPackOwned(data)
end
function Inventory.validate(raw)
    if type(raw)~="table" or type(raw.owned)~="table" or type(raw.equipped)~="table"
        or type(raw.favorites)~="table" or not integer(raw.shards,Shop.ShardLimit) then return nil end
    local data=Inventory.new(); data.shards=raw.shards
    if raw.shardSequence~=nil then
        if not integer(raw.shardSequence,2^52) then return nil end
        data.shardSequence=raw.shardSequence
    end
    if raw.promoThrough~=nil and not integer(raw.promoThrough,2^52) then return nil end
    data.promoThrough=raw.promoThrough or 0
    if raw.passTokens~=nil and not integer(raw.passTokens,2^52) then return nil end
    data.passTokens=raw.passTokens or 0
    if raw.passReceipts~=nil and type(raw.passReceipts)~="table" then return nil end
    for key,paid in raw.passReceipts or {} do
        if type(key)~="string" or #key==0 or #key>128 or paid~=true then return nil end
        data.passReceipts[key]=true
    end
    if raw.passes~=nil and type(raw.passes)~="table" then return nil end
    local seasons=raw.passes or {season1=raw.season1Pass}
    for id,state in seasons do
        if type(id)~="string" or not id:match("^season%d+$") then return nil end
        data.passes[id]=Pass.validate(state)
        if not data.passes[id] then return nil end
    end
    data.daily=Daily.validate(raw.daily)
    if not data.daily then return nil end
    data.stats=Stats.validate(raw.stats)
    if not data.stats then return nil end
    -- Existing players who already know the flow do not get an introductory walkthrough.
    data.tutorialEnded=raw.tutorialEnded==true or raw.tutorialEnded==nil
        and (data.stats.matchesPlayed>0 or data.daily.day>1 or (type(raw.openSequence)=="number" and raw.openSequence>0))
    data.tutorialDuelDone=raw.tutorialDuelDone==true
    data.quests=Quests.validate(raw.quests)
    if not data.quests then return nil end
    if raw.stats==nil and integer(raw.openSequence,Stats.Limit) then data.stats.cratesOpened=raw.openSequence end
    if raw.retirementSequence~=nil and not integer(raw.retirementSequence,2^52) then return nil end
    data.retirementSequence=raw.retirementSequence or 0
    if raw.retirementNotice~=nil then
        local notice=raw.retirementNotice
        if type(notice)~="table" or not integer(notice.sequence,2^52) or notice.sequence<1
            or notice.sequence~=data.retirementSequence or type(notice.items)~="table" or #notice.items<1 or #notice.items>1000
            or not integer(notice.totalShards,2^52) then return nil end
        local rows,total,seen={},0,{}
        for index,row in notice.items do
            if type(index)~="number" or index%1~=0 or index<1 or index>#notice.items or type(row)~="table"
                or type(row.id)~="string" or #row.id>64 or seen[row.id]
                or type(row.name)~="string" or #row.name>80 or type(row.rarity)~="string" or #row.rarity>32
                or not integer(row.quantity,2^52) or row.quantity<1 or not integer(row.shards,2^52) then return nil end
            seen[row.id]=true; total+=row.shards
            table.insert(rows,{id=row.id,name=row.name,rarity=row.rarity,quantity=row.quantity,shards=row.shards})
        end
        if total~=notice.totalShards then return nil end
        data.retirementNotice={sequence=notice.sequence,items=rows,totalShards=total}
    end
    if raw.openSequence~=nil and not integer(raw.openSequence,2^52) then return nil end
    data.openSequence=raw.openSequence or 0
    data.reducedEffects=raw.reducedEffects==true
    data.musicMuted=raw.musicMuted==true
    data.soundEffectsMuted=raw.soundEffectsMuted==true
    if raw.wins~=nil and type(raw.wins)~="table" then return nil end
    for key,expires in raw.wins or {} do
        if type(key)~="string" or not integer(expires,2^52) then return nil end
        if expires>os.time() then data.wins[key]=expires end
    end
    if raw.crateChance~=nil then
        if not Drop.validChance(raw.crateChance) then return nil end
        data.crateChance=raw.crateChance
    end
    if raw.dropReceipts~=nil or raw.dropOrder~=nil then
        if type(raw.dropReceipts)~="table" or type(raw.dropOrder)~="table" or #raw.dropOrder>Drop.ReceiptLimit then return nil end
        local seen={}
        for index,key in raw.dropOrder do
            if not integer(index,#raw.dropOrder) or index<1 or type(key)~="string" or #key<1 or #key>160 or seen[key] then return nil end
            seen[key]=true;local r=raw.dropReceipts[key]
            if type(r)~="table" or r.key~=key or not integer(r.expires,2^52)
                or (r.outcome~="win" and r.outcome~="loss") or (r.bot~=nil and (r.bot~=true or r.outcome~="win"))
                or not (r.bot and Drop.validBotChance(r.chance) or not r.bot and Drop.validChance(r.chance)) or not Drop.validChance(r.nextChance)
                or type(r.awarded)~="boolean" or (r.crates~=nil and (r.crates~=2 or not r.awarded)) then return nil end
            if r.outcome=="win" then
                if type(r.landing)~="number" or r.landing~=r.landing or r.landing<0 or r.landing>=1
                    or r.awarded~=(r.landing<r.chance/100) then return nil end
            elseif r.landing~=nil or r.awarded then return nil end
            if r.expires>os.time() then
                if data.wins[key]~=r.expires then return nil end
                data.dropReceipts[key]=table.clone(r);table.insert(data.dropOrder,key)
            end
        end
        for key in raw.dropReceipts do if not seen[key] then return nil end end
    end
    if raw.boosts~=nil then
        if type(raw.boosts)~="table" then return nil end
        for kind in data.boosts do
            local expires=raw.boosts[kind]
            if expires~=nil and not integer(expires,2^52) then return nil end
            data.boosts[kind]=expires or 0
        end
    end
    if raw.purchases~=nil or raw.purchaseOrder~=nil then
        if type(raw.purchases)~="table" or type(raw.purchaseOrder)~="table" or #raw.purchaseOrder>Shop.LedgerLimit then return nil end
        local seen={}
        for index,id in raw.purchaseOrder do
            if not integer(index,#raw.purchaseOrder) or index<1 or type(id)~="string" or #id<1 or #id>128 or seen[id]
                or raw.purchases[id]~=true then return nil end
            seen[id]=true;data.purchases[id]=true;table.insert(data.purchaseOrder,id)
        end
        for id in raw.purchases do if not seen[id] then return nil end end
    end
    for id,count in raw.owned do
        if type(id)~="string" or not integer(count,id=="crate_season1" and 3000000 or 1000000) then return nil end
        -- Preserve unknown IDs for saves written by a newer catalog/server.
        if not Catalog.retired[id] and count>0 then
            local target=(Catalog.crateAliases or {})[id] or id
            data.owned[target]=(data.owned[target] or 0)+count
        end
    end
    if (data.owned.crate_season1 or 0)>3000000 then return nil end
    if raw.paidBoostUntil~=nil then
        if not integer(raw.paidBoostUntil,data.boosts.crate) then return nil end
        data.paidBoostUntil=raw.paidBoostUntil
    elseif next(data.purchases) or data.shardSequence>0 then data.paidBoostUntil=data.boosts.crate end
    if raw.paidTokens~=nil and type(raw.paidTokens)~="table" then return nil end
    for id,count in raw.paidTokens or {} do
        if type(id)~="string" or not integer(count,data.owned[id] or 0) then return nil end
        if count>0 then data.paidTokens[id]=count end
    end
    if not raw.paidTokens and data.shardSequence>0 then
        for id,count in data.owned do
            if id:match("^token_crate_") then data.paidTokens[id]=count end
        end
    end
    if raw.paidCrates==nil then
        -- Legacy receipts only record purchase IDs, never the product or quantity.
        -- Preserve ambiguous balances, but don't let them bypass restrictions.
        for _,section in Shop.sections do
            local id=section.crateId
            if id and (next(data.purchases) or data.passes[Pass.Id].premium>0 or section.id=="christmas") then
                data.paidCrates[id]=data.owned[id]
            end
        end
    elseif type(raw.paidCrates)=="table" then
        for id,count in raw.paidCrates do
            if type(id)~="string" or not integer(count,data.owned[id] or 0) then return nil end
            if count>0 then data.paidCrates[id]=count end
        end
    else return nil end
    for category,id in raw.equipped do
        local item=Catalog.byId[id]
        if item and item.category==category and category~="crates" and category~="tokens" and Inventory.owns(data,id) then data.equipped[category]=id end
    end
    for id,value in raw.favorites do local target=(Catalog.crateAliases or {})[id] or id;if value==true and Inventory.owns(data,target) then data.favorites[target]=true end end
    if type(raw.receiptOrder)=="table" and type(raw.receipts)=="table" then
        for _,key in raw.receiptOrder do
            local r=raw.receipts[key]
            local crateId=type(r)=="table" and ((Catalog.crateAliases or {})[r.crateId] or r.crateId)
            if #data.receiptOrder<24 and type(key)=="string" and #key<=64 and type(r)=="table"
                and Catalog.byId[r.itemId] and Catalog.byId[crateId] and integer(r.shards,1000000000)
                and type(r.duplicate)=="boolean" then
                data.receipts[key]={itemId=r.itemId,crateId=crateId,shards=r.shards,duplicate=r.duplicate,requestId=key}
                if r.batchCount==3 or r.batchCount==5 then data.receipts[key].batchCount=r.batchCount end
                table.insert(data.receiptOrder,key)
            end
        end
    end
    -- Reconciliation is pure and deterministic so UpdateAsync can retry safely.
    -- Removed ownership and the credit/notice are saved in the same leased write.
    local removals={}
    for id,item in Catalog.retired do
        local count=raw.owned[id] or 0
        if count>0 then removals[id]=item.category=="crates" and count or 1 end
    end
    for category,id in raw.equipped do
        local item=Catalog.retired[id]
        if item and item.category==category and not removals[id] then removals[id]=1 end
    end
    if next(removals) then
        if data.retirementSequence>=2^52 then return nil end
        data.retirementSequence+=1
        local notice=data.retirementNotice or {items={},totalShards=0}
        notice.sequence=data.retirementSequence
        local ids={}; for id in removals do table.insert(ids,id) end; table.sort(ids)
        for _,id in ids do
            local item=Catalog.retired[id]; local quantity=removals[id]
            local credit=math.min(1000000000-data.shards,(Catalog.duplicateValues[item.rarity] or Catalog.duplicateValues.Common)*quantity)
            data.shards+=credit; notice.totalShards+=credit
            local entry
            for _,row in notice.items do if row.id==id then entry=row; break end end
            if entry then
                entry.quantity+=quantity; entry.shards+=credit
            else table.insert(notice.items,{id=id,name=item.name,rarity=item.rarity,quantity=quantity,shards=credit}) end
        end
        data.retirementNotice=notice
    end
    Inventory.deliverDailyPack(data)
    return data
end
-- Validate the entire pack before delivering any part of the entitlement.
function Inventory.deliverDailyPack(data)
    if not data.daily.packEarned or data.daily.packDelivered or #Daily.PackItems==0 then return end
    for _,id in Daily.PackItems do
        local item=Catalog.byId[id]
        if not item or item.default or item.category=="crates" or item.category=="tokens" then return end
    end
    for _,id in Daily.PackItems do data.owned[id]=1 end
    data.daily.packDelivered=true
end
function Inventory.checkIn(data,key,now)
    now=now or os.time()
    if not integer(now,2^52) or type(key)~="string" then return false,"Invalid check-in." end
    local state=data.daily
    -- A durable monotonically increasing key rejects stale and replayed requests,
    -- including a delayed request arriving after tomorrow's reward unlocks.
    if key~="daily:"..(state.sequence+1) then return false,"Check-in already recorded. Refresh to see your reward." end
    local status=Daily.status(data)
    if not status.claimable then return false,"Log in on another day to unlock the next reward." end
    if state.sequence>=2^52 then return false,"Check-in unavailable." end
    local reward=Daily.reward(status.day)
    if reward.id then
        local item=Catalog.byId[reward.id]
        if not item or Catalog.retired[reward.id] then return false,"Today's reward is temporarily unavailable." end
        local count=(data.owned[reward.id] or 0)+reward.quantity
        if count>(reward.kind=="crates" and 3000000 or 1000000) then return false,"Inventory full. Use some rewards before checking in." end
        data.owned[reward.id]=count
    else state.packEarned=true end
    state.day=status.day;state.lastClaim=now;state.sequence+=1
    Inventory.deliverDailyPack(data)
    return true,reward
end
function Inventory.ackRetirements(data,sequence)
    local notice=data.retirementNotice
    if not notice and sequence==tostring(data.retirementSequence) then return true,nil,true end
    if not notice or sequence~=tostring(notice.sequence) then return false,"The item notice changed. Please review the latest list." end
    data.retirementNotice=nil
    return true
end
function Inventory.equip(data,id)
    local item=Catalog.byId[id]
    if not item or (item.category=="crates" or item.category=="tokens") or not Inventory.owns(data,id) then return false,"You do not own this cosmetic." end
    data.equipped[item.category]=data.equipped[item.category]==id and Catalog.defaults[item.category] or id
    return true
end
function Inventory.setLoadout(data,id)
    local anchor=Catalog.byId[id]
    if not anchor or not anchor.collectionId then return nil end
    local loadout={}
    for _,item in Catalog.setItems(anchor) do
        local category=item.category
        if Catalog.defaults[category] and Inventory.owns(data,item.id)
            and (not loadout[category] or data.equipped[category]==item.id) then
            loadout[category]=item.id
        end
    end
    if Catalog.defaults[anchor.category] and Inventory.owns(data,id) then
        loadout[anchor.category]=id
    end
    return next(loadout) and loadout or nil
end
function Inventory.equipSet(data,id)
    local loadout=Inventory.setLoadout(data,id)
    if not loadout then return false,"You do not own an equippable piece of this set." end
    for category,itemId in loadout do data.equipped[category]=itemId end
    return true
end
function Inventory.favorite(data,id)
    if not Inventory.owns(data,id) then return false,"You do not own this item." end
    data.favorites[id]=not data.favorites[id] or nil
    return true
end
-- Paid units are a subset of the displayed balance. Spend these first when eligible.
function Inventory.availableCrates(data,id,allowed)
    id=(Catalog.crateAliases or {})[id] or id
    local total=data.owned[id] or 0
    return allowed==true and total or total-(data.paidCrates[id] or 0)
end
local function markPaid(data,id,amount)
    data.paidCrates[id]=(data.paidCrates[id] or 0)+amount
end
local function consumeCrates(data,id,count,allowed)
    local paid=data.paidCrates[id] or 0
    local spent=allowed and math.min(paid,count) or 0
    data.paidCrates[id]=paid>spent and paid-spent or nil
    local left=data.owned[id]-count
    data.owned[id]=left>0 and left or nil
    if left==0 then data.favorites[id]=nil end
    return spent
end

-- Token receipts outlive the rotating shop receipt list. Never auto-spend a purchase.
function Inventory.creditPassToken(data,receipt)
    if type(receipt)~="string" or #receipt==0 or #receipt>128 then return false,"Invalid receipt." end
    if data.passReceipts[receipt] then return true,nil,true end
    if data.passTokens>=2^52 then return false,"Token inventory full." end
    data.passReceipts[receipt]=true
    data.passTokens+=1
    return true
end

function Inventory.unlockPass(data,requestedSeason,allowed)
    if not Pass.Active or requestedSeason~=Pass.Id then return false,"This season is not active." end
    if allowed~=true then return false,"Premium rewards unavailable." end
    local state=data.passes[Pass.Id]
    if state.unlocked then return false,"Premium already unlocked this season." end
    if data.passTokens<1 then return false,"You need a Season Pass Unlock Token." end
    data.passTokens-=1
    state.unlocked=true
    return true
end

function Inventory.claimPass(data,xp,allowed)
    if not Pass.Active then return false,"Season 1 is closed." end
    local state,tier=data.passes[Pass.Id],Pass.tier(xp)
    local premium=state.unlocked and allowed==true
    local count=Pass.available(state,tier,premium)
    if count==0 then return false,"No new rewards to claim." end
    local items,paid={},{}
    for _,track in {"free","premium"} do
        if track=="premium" and not premium then continue end
        for n=state[track]+1,tier do
            local reward=Pass.reward(n,track=="premium")
            items[reward.id]=(items[reward.id] or 0)+reward.quantity
            if track=="premium" then paid[reward.id]=(paid[reward.id] or 0)+reward.quantity end
        end
    end
    for id,amount in items do
        if id~="xp" and (not Catalog.byId[id] or (data.owned[id] or 0)+amount>GrantStackLimit) then
            return false,"Make room in Inventory before claiming."
        end
    end
    for id,amount in items do
        if id~="xp" then Inventory.grant(data,id,amount) end
    end
    for id,amount in paid do markPaid(data,id,amount) end
    state.free=math.max(state.free,tier)
    if premium then state.premium=math.max(state.premium,tier) end
    return true,{count=count,items=items}
end

function Inventory.grant(data,id,amount)
    local item=Catalog.byId[id]
    if not item or not integer(amount,1000) or amount<1 then return false,"Invalid grant." end
    if item.category=="crates" or item.category=="tokens" then data.owned[id]=math.max(data.owned[id] or 0,math.min(GrantStackLimit,(data.owned[id] or 0)+amount))
    elseif not item.default then data.owned[id]=1 end
    return true
end
function Inventory.claimQuest(data,key,now)
    local quests=assert(Quests.validate(data.quests))
    local ok,reward=Quests.claim(quests,data.stats,key,now,data.owned)
    if not ok then return false,reward end
    if reward.items then
        local owned=table.clone(data.owned)
        local candidate={owned=owned}
        for _,item in reward.items do
            if (owned[item.id] or 0)+item.quantity>GrantStackLimit then
                return false,"Inventory full. Use some rewards before claiming."
            end
            local granted,message=Inventory.grant(candidate,item.id,item.quantity)
            if not granted then return false,message end
        end
        data.owned=owned
    end
    data.quests=quests
    return true,reward
end
local function awardQuestSet(data,kind)
    local quantity=Quests.SetBonusCrates[kind]
    local ok,message=Inventory.grant(data,SeasonOne.id,quantity)
    if not ok then return false,message end
    data.quests[kind].bonusAwarded=true
    return true,{kind=kind,quantity=quantity,owned=data.owned[SeasonOne.id]}
end

-- Bank an earned bonus before the completed rotation is replaced.
function Inventory.rollQuests(data,now)
    for kind in Quests.SetBonusCrates do
        if Quests.period(kind,now)>data.quests[kind].period and Quests.setBonusReady(data.quests,kind) then
            awardQuestSet(data,kind)
        end
    end
    Quests.roll(data.quests,now)
end

function Inventory.claimQuestSet(data,key,now)
    if type(key)~="string" then return false,"Invalid challenge reward." end
    local kind,period=key:match("^(%a+):(%d+)$")
    if not Quests.SetBonusCrates[kind] then return false,"Invalid challenge reward." end
    local rotation=data.quests[kind]
    if period~=tostring(rotation.period) or rotation.period~=Quests.period(kind,now) then
        return false,"These challenges have reset. Earned crates are added to your inventory."
    end
    if rotation.bonusAwarded then return false,"Crates already claimed." end
    if not Quests.setBonusReady(data.quests,kind) then return false,"Complete all three challenges first." end
    return awardQuestSet(data,kind)
end
function Inventory.exchangeChristmas(data,id)
    local cost=type(id)=="string" and Shop.ChristmasCosts[id]
    if not cost then return false,"Invalid exchange." end
    local remaining=(data.owned[Shop.CrateId] or 0)-cost
    if remaining<0 then return false,"Not enough Season 1 crates." end
    local target=Shop.sectionById.christmas.crateId
    local quantity=Shop.byId[id].quantity
    local total=(data.owned[target] or 0)+quantity
    if total>1000000 then return false,"Chest inventory full." end
    local spent=consumeCrates(data,Shop.CrateId,cost,true)
    data.owned[target]=total
    if spent>0 then markPaid(data,target,math.ceil(spent*quantity/cost)) end
    return true,{productId=id,quantity=quantity,owned=total,exchange=true}
end

-- One confirmed exchange per sequence, including after a save retry or reconnect.
function Inventory.spendShards(data,id,sequence)
    local offer=Shop.byReward[id]
    if not offer then return false,"Unknown reward." end
    if sequence~=data.shardSequence+1 then return false,"Inventory changed. Check your balance." end
    if data.shards<offer.shardCost then return false,"Not enough Shards." end
    if (data.owned[id] or 0)>=GrantStackLimit then return false,"Token inventory full." end
    if id~=Shop.KeyId then
        local item=Catalog.byId[id]
        if not item or not item.tokenKind then return false,"Token unavailable." end
    end
    data.owned[id]=(data.owned[id] or 0)+1
    if Shop.randomOffer(offer) then data.paidTokens[id]=(data.paidTokens[id] or 0)+1 end
    data.shards-=offer.shardCost
    data.shardSequence=sequence
    return true
end

-- Only active crate cosmetics can be chosen. A default or an unrelated piece cannot start a set.
local collectible={}
for _,crate in Catalog.items do
    if crate.category=="crates" and not crate.unreleased then
        for _,row in crate.rewards or {} do
            local item=Catalog.byId[row.id]
            if row.weight>0 and item and Catalog.defaults[item.category] and item.collectionId
                and not (item.default or item.dailyExclusive or item.prestigePack or item.unreleased) then
                collectible[item.id]=true
            end
        end
    end
end
function Inventory.canUnlockPiece(data,id)
    if not collectible[id] or Inventory.owns(data,id) then return false end
    for _,piece in Catalog.setItems(Catalog.byId[id]) do
        if not piece.default and Catalog.defaults[piece.category] and Inventory.owns(data,piece.id) then return true end
    end
    return false
end
function Inventory.unlockPiece(data,id)
    local keys=data.owned[Shop.KeyId] or 0
    if keys<1 then return false,"You need a Collection Key." end
    if not Inventory.canUnlockPiece(data,id) then return false,"Choose a missing piece from a set you have started." end
    data.owned[id]=1
    data.owned[Shop.KeyId]=keys>1 and keys-1 or nil
    return true
end

-- Robux purchase delivery. purchaseId is Roblox's receipt ID; a replayed receipt grants nothing twice.
function Inventory.purchase(data,productId,purchaseId,now)
    local product=Shop.byId[productId]
    if not product then return false,"Unknown shop item." end
    if type(purchaseId)~="string" or #purchaseId<1 or #purchaseId>128 then return false,"Invalid purchase." end
    now=now or os.time()
    if not integer(now,2^52) then return false,"Invalid purchase." end
    if data.purchases[purchaseId] then return true,nil,true end
    local receipt={productId=product.id,purchaseId=purchaseId}
    if product.shards then
        if data.shards+product.shards>Shop.ShardLimit then return false,"Shard wallet full." end
        data.shards+=product.shards
        receipt.shards=product.shards;receipt.balance=data.shards
    elseif product.quantity then
        local crateId=Shop.sectionById[product.section].crateId
        local total=(data.owned[crateId] or 0)+product.quantity
        if total>(crateId==Shop.CrateId and 3000000 or 1000000) then return false,"Chest inventory full." end
        data.owned[crateId]=total
        markPaid(data,crateId,product.quantity)
        receipt.quantity=product.quantity;receipt.owned=total
    else
        local expires=math.max(now,data.boosts[product.section] or 0)+product.minutes*60
        if expires-now>Shop.MaxBoostSeconds then return false,"Token time is full." end
        data.boosts[product.section]=expires
        if product.section=="crate" then
            data.paidBoostUntil=math.max(now,data.paidBoostUntil)+product.minutes*60
        end
        receipt.boost=product.section;receipt.minutes=product.minutes;receipt.expires=expires
    end
    data.purchases[purchaseId]=true;table.insert(data.purchaseOrder,purchaseId)
    if #data.purchaseOrder>Shop.LedgerLimit then data.purchases[table.remove(data.purchaseOrder,1)]=nil end
    return true,receipt
end
-- Only bot wins supply a difficulty. Bot losses skip the reward entirely.
function Inventory.matchReward(data,key,expires,outcome,roll,now,botLevel)
    if type(key)~="string" or #key<1 or #key>160 or not integer(expires,2^52) then return false,"Invalid match reward." end
    if expires<=os.time() then return false,"Reward expired." end
    if outcome~="win" and outcome~="loss" then return false,"Invalid match outcome." end
    -- Retain the legacy expiry ledger even after the bounded display receipt is evicted.
    if data.wins[key] then
        local receipt=data.dropReceipts[key]
        if receipt and receipt.outcome~=outcome then return false,"Match result already recorded." end
        return true,receipt and table.clone(receipt),true
    end
    if outcome=="win" and (type(roll)~="number" or roll~=roll or roll<0 or roll>1) then return false,"Invalid crate roll." end
    local receipt
    if botLevel then
        if outcome~="win" then return false,"Invalid match outcome." end
        receipt=Drop.resolveBot(data.crateChance,roll,botLevel)
        if not receipt then return false,"Invalid bot difficulty." end
    else
        receipt=Drop.resolve(data.crateChance,outcome,roll)
    end
    -- An active Double Crates token doubles a crate won from this match.
    local crates=receipt.awarded and (Inventory.boostActive(data,"crate",now) and 2 or 1) or 0
    if crates>0 and (data.owned.crate_season1 or 0)+crates>1000000 then return false,"Chest inventory full." end
    receipt.key=key;receipt.expires=expires
    data.wins[key]=expires
    data.crateChance=receipt.nextChance
    if crates>0 then Inventory.grant(data,"crate_season1",crates) end
    if crates==2 then
        receipt.crates=2
        if data.paidBoostUntil>(now or os.time()) then markPaid(data,"crate_season1",1) end
    end
    data.dropReceipts[key]=receipt;table.insert(data.dropOrder,key)
    if #data.dropOrder>Drop.ReceiptLimit then data.dropReceipts[table.remove(data.dropOrder,1)]=nil end
    return true,table.clone(receipt)
end
Inventory.PaidBlocked="Paid crates unavailable. You can still open earned crates."
Inventory.WalletBlocked="Spend some Shards to make room for duplicate rewards."
local maxDuplicate=0
for _,value in Catalog.duplicateValues do maxDuplicate=math.max(maxDuplicate,value) end
function Inventory.open(data,id,key,roll,allowed)
    id=(Catalog.crateAliases or {})[id] or id
    if type(key)~="string" or #key<1 or #key>64 then return false,"Invalid request." end
    if data.receipts[key] then
        if data.receipts[key].crateId~=id or data.receipts[key].batchCount then return false,"Request already used." end
        return true,data.receipts[key],true
    end
    local crate=Catalog.byId[id]
    if not crate or not crate.rewards or (data.owned[id] or 0)<1 then return false,"You do not own this crate." end
    if Inventory.availableCrates(data,id,allowed)<1 then return false,Inventory.PaidBlocked end
    if data.shards+maxDuplicate>Shop.ShardLimit then return false,Inventory.WalletBlocked end
    local sequence=tonumber(key:match("^open:(%d+)$"))
    if sequence and sequence~=data.openSequence+1 then return false,"Opening expired." end
    local value=type(roll)=="number" and roll or roll:NextNumber()
    local selected=Catalog.roll(crate,value)
    if sequence then data.openSequence=sequence end
    local item=Catalog.byId[selected]
    local duplicate=item.category~="tokens" and Inventory.owns(data,selected)
    local shards=duplicate and Catalog.duplicateValues[item.rarity] or 0
    consumeCrates(data,id,1,allowed==true)
    if duplicate then data.shards=math.min(1000000000,data.shards+shards) else data.owned[selected]=(data.owned[selected] or 0)+1 end
    local receipt={itemId=selected,crateId=id,duplicate=duplicate,shards=shards,requestId=key}
    data.stats.cratesOpened=math.min(Stats.Limit,data.stats.cratesOpened+1)
    local now=os.time()
    Inventory.rollQuests(data,now)
    Quests.progress(data.quests,"crates",1,now)
    data.receipts[key]=receipt; table.insert(data.receiptOrder,key)
    if #data.receiptOrder>24 then data.receipts[table.remove(data.receiptOrder,1)]=nil end
    return true,receipt
end
-- A batch uses consecutive durable opening keys and commits in the same inventory mutation.
function Inventory.openMany(data,id,key,count,rolls,allowed)
    if count~=3 and count~=5 then return false,"Invalid crate count." end
    id=(Catalog.crateAliases or {})[id] or id
    if type(key)~="string" then return false,"Invalid request." end
    local first=tonumber(key:match("^open:(%d+)$"))
    if not first then return false,"Invalid request." end
    local previous=data.receipts[key]
    if previous then
        if previous.crateId~=id or previous.batchCount~=count then return false,"Request already used." end
        local results={}
        for i=1,count do
            local receipt=data.receipts["open:"..(first+i-1)]
            if not receipt or receipt.crateId~=id then return false,"Opening expired." end
            table.insert(results,receipt)
        end
        return true,results,true
    end
    if first~=data.openSequence+1 then return false,"Opening expired." end
    if not Catalog.byId[id] or not Catalog.byId[id].rewards or (data.owned[id] or 0)<count then return false,"Not enough crates." end
    if Inventory.availableCrates(data,id,allowed)<count then return false,Inventory.PaidBlocked end
    if data.shards+count*maxDuplicate>Shop.ShardLimit then return false,Inventory.WalletBlocked end
    if type(rolls)~="table" or #rolls~=count then return false,"Invalid rolls." end
    for _,roll in rolls do if type(roll)~="number" or roll~=roll or roll<0 or roll>1 then return false,"Invalid rolls." end end
    local results={}
    for i=1,count do
        local ok,receipt=Inventory.open(data,id,"open:"..(first+i-1),rolls[i],allowed)
        assert(ok,receipt);table.insert(results,receipt)
    end
    results[1].batchCount=count
    return true,results
end
function Inventory.useToken(data,id,now,allowed)
    local item=Catalog.byId[id]
    if not item or not item.tokenKind or (data.owned[id] or 0)<1 then return false,"You do not own this token." end
    now=now or os.time()
    local expires=math.max(now,data.boosts[item.tokenKind] or 0)+item.minutes*60
    if expires-now>require(script.Parent.ShopCatalog).MaxBoostSeconds then return false,"Token time is full." end
    local paid=data.paidTokens[id] or 0
    if paid>0 and allowed==true then
        data.paidTokens[id]=paid>1 and paid-1 or nil
        data.paidBoostUntil=math.max(now,data.paidBoostUntil)+item.minutes*60
    elseif paid>=data.owned[id] then return false,"Paid crate boosts are unavailable." end
    data.owned[id]-=1;if data.owned[id]==0 then data.owned[id]=nil;data.favorites[id]=nil end
    data.boosts[item.tokenKind]=expires
    return true
end
return Inventory
