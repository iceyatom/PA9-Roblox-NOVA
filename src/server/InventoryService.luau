local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local shared=game.ReplicatedStorage.NOVA
local Model=require(shared.Inventory)
local Shop=require(shared.ShopCatalog)
local Pass=require(shared.BattlePass)
local Daily=require(shared.DailyRewards)
local Catalog=require(shared.InventoryCatalog)
local PrestigePacks=require(shared.PrestigePacks)
local Store=require(script.Parent.InventoryStore)
local Stats=require(shared.Stats)
local SeasonOne=require(shared.SeasonOne)
local Config=require(shared.Config)
local Quests=require(shared.Quests)
local Service={}
Service.__index=Service

function Service.new()
    local self=setmetatable({records={},closing=false,random=Random.new(),session=Http:GenerateGUID(false)},Service)
    if not Run:IsStudio() then
        self.storage=Store.new(game:GetService("DataStoreService"):GetDataStore("NOVA_Inventory_v1"),self.session)
    end
    self.changed=Instance.new("RemoteEvent")
    self.changed.Name="InventoryState"; self.changed.Parent=shared
    local request=Instance.new("RemoteFunction")
    request.Name="InventoryRequest"; request.Parent=shared
    request.OnServerInvoke=function(player,action,id,key,...)
        if select("#",...)~=0 then return {ok=false,message="Invalid request."} end
        return self:request(player,action,id,key)
    end
    local grant=Instance.new("BindableFunction")
    grant.Name="GrantInventory"; grant.Parent=script.Parent
    grant.OnInvoke=function(player,id,amount)
        assert(typeof(player)=="Instance" and player.Parent==Players and self:ready(player),"Inventory unavailable")
        local ok,message=self:mutate(player,function(data)
            if id~="samples" then return Model.grant(data,id,amount or 1) end
            for _,item in Catalog.items do
                if not item.default then Model.grant(data,item.id,item.category=="crates" and 10 or 1) end
            end
            return true
        end)
        assert(ok,message)
        return self:snapshot(player)
    end
    task.spawn(function()
        while not self.closing do
            task.wait(25)
            for player,r in self.records do
                if not r.leaving and not r.busy then task.spawn(function() self:maintain(player,r) end) end
            end
        end
    end)
    game:BindToClose(function()
        self.closing=true
        for player in self.records do task.spawn(function() self:remove(player) end) end
        local deadline=os.clock()+25
        while next(self.records) and os.clock()<deadline do task.wait(.1) end
    end)
    return self
end

function Service:ready(player)
    local r=self.records[player]
    return r~=nil and r.data~=nil and not r.leaving and not r.pending and (not self.storage or r.expires>os.time())
end
function Service:canMoveInTutorial(player)
    local r=self.records[player]
    local data=r and r.data
    if not data then return nil end
    return data.tutorialEnded
end
function Service:needsTutorialDuel(player)
    local data=self.records[player].data
    return not data.tutorialEnded and not data.tutorialDuelDone
end
function Service:snapshot(player)
    local r=self.records[player]
    local data=r and r.data and Model.validate(r.data)
    if data then data.passReceipts=nil end
    return {data=data,version=r and r.version or 0,
        ready=self:ready(player),status=r and r.status or "Loading inventory…"}
end
function Service:publish(player)
    local r=self.records[player]
    if not r or player.Parent~=Players then return end
    player:SetAttribute("InventoryReady",self:ready(player))
    player:SetAttribute("WinStreak",self:winStreak(player))
    if r.data then
        player:SetAttribute("ReducedEffects",r.data.reducedEffects)
        player:SetAttribute("MusicMuted",r.data.musicMuted)
        player:SetAttribute("SoundEffectsMuted",r.data.soundEffectsMuted)
        local redeemed=0
        for index,pack in PrestigePacks.list do
            if PrestigePacks.owned(r.data.owned,pack) then redeemed+=2^(index-1) end
        end
        player:SetAttribute("RedeemedPrestigePacks",redeemed)
        for category,id in r.data.equipped do player:SetAttribute("Cosmetic_"..category,id) end
    end
    self.changed:FireClient(player,self:snapshot(player))
    if r.data and self.statsChanged then self.statsChanged(player,r.data.stats) end
    self:payQuests(player,r)
    if self.passChanged and r.data and r.passThrough~=r.data.passes[Pass.Id].free then
        r.passThrough=r.data.passes[Pass.Id].free
        self.passChanged(player)
    end
end
-- Quest XP lives in the separate progression profile. Pay only the claimed total
-- that this profile has committed, so a failed or repeated save never pays twice.
function Service:payQuests(player,r)
    if not r.data then return end
    local total=r.data.quests.claimedXP
    if r.questPaid==nil then r.questPaid=total end
    if total>r.questPaid and self.questXP and self.questXP(player,total-r.questPaid) then r.questPaid=total end
end
function Service:view(player)
    local r=self.records[player]
    return r and r.data and table.clone(r.data.equipped) or table.clone(Catalog.defaults)
end
function Service:load(player)
    if self.records[player] then return end
    local r={version=0,status="Loading inventory…",statsQueue={}}
    self.records[player]=r
    self:maintain(player,r)
end
-- A timed-out write has an unknown outcome. Keep its exact candidate (including
-- the roll/receipt) until acknowledged or until a fresh leased load reconciles it.
function Service:flush(player,r)
    local candidate=r.pending
    local profile={data=candidate or r.data,expires=r.expires}
    for attempt=1,3 do
        if not self.storage or self.storage:save(player.UserId,profile,false) then
            r.data=profile.data; r.expires=profile.expires; r.pending=nil
            self:ackStats(r)
            if candidate then r.version+=1 end
            local opening=r.pendingCrateDisplay
            r.pendingCrateDisplay=nil
            if opening then task.defer(self.crateOpened,player,opening) end
            r.status=self.storage and "Inventory saved." or "Studio session inventory"
            return true
        end
        if r.expires<=os.time() then break end
        if attempt<3 then task.wait(2^(attempt-1)) end
    end
    r.status="Inventory save delayed. Retrying automatically…"
    return false
end
function Service:maintain(player,r)
    if r.busy or r.leaving then return end
    r.busy=true
    if not r.data or self.storage and r.expires<=os.time() then
        local profile
        for attempt=1,3 do
            if self.storage then profile=self.storage:load(player.UserId)
            else profile={data=Model.new(),expires=math.huge} end
            if profile or r.leaving then break end
            if attempt<3 then task.wait(2^(attempt-1)) end
        end
        if profile then
            r.data=profile.data; r.expires=profile.expires; r.pending=nil; r.pendingCrateDisplay=nil; r.version+=1
            if r.questPaid==nil then r.questPaid=r.data.quests.claimedXP end
            r.status=self.storage and "Inventory saved." or "Studio session inventory"
        else r.status="Inventory unavailable. Retrying automatically…" end
    end
    if r.data and (not self.storage or r.expires>os.time()) then
        if r.pending then self:flush(player,r) end
        if not r.pending then
            -- Record each UTC day the player is present in the same leased save as inventory.
            local now=os.time()
            local login=Daily.canRecordLogin(r.data.daily,now)
            if login or #(r.statsQueue or {})>0 or r.tutorialDuelFinished and not r.data.tutorialDuelDone or Quests.stale(r.data.quests,now) then
                r.pending=Model.validate(r.data)
                if login then Daily.recordLogin(r.pending.daily,now) end
                self:mergeStats(r,r.pending)
            end
            if r.pending or self.storage then self:flush(player,r) end
        end
    end
    r.busy=false; self:publish(player)
end
function Service:mutate(player,change)
    local r=self.records[player]
    while r and r.busy and not r.leaving do task.wait() end
    if not self:ready(player) then return false,"Inventory unavailable. Retrying…" end
    r.busy=true
    local data=Model.validate(r.data)
    self:mergeStats(r,data)
    local ok,result,replay=change(data)
    if ok and not replay then
        r.pending=data
        ok=self:flush(player,r)
        if not ok then result="Reward saving. Retry to check the result." end
    end
    r.busy=false; self:publish(player)
    return ok,result,replay
end
local function receivedResult(stats,quests,event)
    -- Older Party results have only a quest receipt. Never replay them as new wins.
    return stats.receipts[event.key]==true or (event.party and table.find(quests.partyReceipts,event.key)~=nil)
end

-- Bounded batches keep every queued result in the receipt window until its save
-- is acknowledged, including an UpdateAsync timeout after the write committed.
function Service:mergeStats(r,data)
    if r.tutorialDuelFinished then data.tutorialDuelDone=true end
    for i=1,math.min(64,#(r.statsQueue or {})) do
        local event=r.statsQueue[i]
        if not receivedResult(data.stats,data.quests,event) then
            assert(Stats.record(data.stats,event),"Invalid server stats event")
            if event.tournament=="won" then
                -- The win receipt and its prize commit in the same profile write.
                assert(Model.grant(data,SeasonOne.id,Config.TournamentPrize))
            elseif not event.tournament then
                Model.rollQuests(data,event.time or os.time())
                Quests.record(data.quests,event)
            end
        end
    end
    Model.rollQuests(data,os.time())
end
function Service:finishTutorialDuel(player)
    local r=self.records[player]
    if not r or r.leaving or r.tutorialDuelFinished or r.data and r.data.tutorialDuelDone then return end
    r.tutorialDuelFinished=true
    task.defer(function()
        if self.records[player]==r then self:maintain(player,r) end
    end)
end
-- Quest rows this result moves, measured against every result already queued.
function Service:questRecap(r,event)
    local base=r.pending or r.data
    if not base then return nil end
    local stats,quests=Stats.validate(base.stats),Quests.validate(base.quests)
    local function apply(e)
        if not e.tournament and not receivedResult(stats,quests,e) and Stats.record(stats,e) then
            Quests.record(quests,e)
        end
    end
    for _,queued in r.statsQueue or {} do apply(queued) end
    local before=Quests.view(quests,stats,event.time,base.owned)
    apply(event)
    return Quests.changes(before,Quests.view(quests,stats,event.time,base.owned))
end
function Service:ackStats(r)
    while r.statsQueue and r.statsQueue[1] and receivedResult(r.data.stats,r.data.quests,r.statsQueue[1]) do
        table.remove(r.statsQueue,1)
    end
end
-- Include queued authoritative results immediately, while their existing profile
-- transaction saves in the background. Replayed receipts cannot add a win twice.
function Service:duelRecord(player)
    local r=self.records[player]
    if not r or not r.data then return nil end
    local stats=Stats.validate(r.data.stats)
    for _,event in r.statsQueue or {} do
        if not receivedResult(stats,r.data.quests,event) then
            assert(Stats.record(stats,event),"Invalid server stats event")
        end
    end
    return {wins=stats.wins,losses=stats.losses,streak=stats.currentWinStreak}
end
function Service:winStreak(player)
    local record=self:duelRecord(player)
    return record and record.streak or 0
end
function Service:recordStats(player,event)
    local r=self.records[player]
    if not r or r.leaving then return end
    r.statsQueue=r.statsQueue or {}
    event.time=event.time or os.time()
    local recap=not event.tournament and self:questRecap(r,event)
    table.insert(r.statsQueue,event)
    player:SetAttribute("WinStreak",self:winStreak(player))
    task.defer(function() if self.records[player]==r then self:maintain(player,r) end end)
    return recap
end
function Service:crateChance(player)
    local r=self.records[player]
    return r and r.data and r.data.crateChance or require(shared.CrateDrop).BaseChance
end
function Service:boostActive(player,kind)
    local r=self.records[player]
    return r~=nil and r.data~=nil and Model.boostActive(r.data,kind)
end
function Service:awardMatch(player,result,expires,outcome,report,botLevel)
    -- Sample once per match delivery, never once per save/retry attempt.
    local roll=outcome=="win" and self.random:NextNumber() or nil
    task.spawn(function()
        local delaySeconds=1
        while self.records[player] and not self.records[player].leaving and os.time()<expires do
            local ok,receipt=self:mutate(player,function(data) return Model.matchReward(data,result,expires,outcome,roll,nil,botLevel) end)
            if ok then
                report(not receipt and "Reward recorded" or receipt.awarded and "Chest earned" or outcome=="loss" and "Chance increased" or "No crate this time",receipt)
                return
            end
            report("Reward unavailable")
            task.wait(delaySeconds)
            delaySeconds=math.min(delaySeconds*2,25)
        end
    end)
end
function Service:remove(player)
    local r=self.records[player]
    if not r or r.leaving then return end
    r.leaving=true
    while r.busy do task.wait() end
    if r.data and (not self.storage or r.expires>os.time()) then
        if r.pending then self:flush(player,r) end
        while not r.pending and (#(r.statsQueue or {})>0 or r.tutorialDuelFinished and not r.data.tutorialDuelDone) do
            r.pending=Model.validate(r.data);self:mergeStats(r,r.pending)
            if not self:flush(player,r) then break end
        end
        if self.statsChanged then self.statsChanged(player,r.data.stats) end
    end
    if self.storage and r.data and r.expires>os.time() then
        if not r.pending or self:flush(player,r) then self.storage:save(player.UserId,r,true) end
    end
    self.records[player]=nil
end
function Service:request(player,action,id,key)
    local r=self.records[player]
    if not r or player.Parent~=Players then return {ok=false,message="Loading inventory…"} end
    local openCount=({open=1,open3=3,open5=5})[action]
    local now=os.clock()
    if now-(r.lastRequest or -math.huge)<.15 then return {ok=false,message="Please wait."} end
    r.lastRequest=now
    if action=="read" and id==nil and key==nil then return {ok=true,profile=self:snapshot(player)} end
    if type(id)~="string" or #id>64 or (not openCount and action~="spendShards" and key~=nil) then return {ok=false,message="Invalid request."} end
    local offer=action=="spendShards" and Shop.byReward[id]
    local needsPolicy=offer and Shop.randomOffer(offer)
    local allowed=(openCount or needsPolicy or action=="claimPass" or action=="unlockPass" or action=="useToken")
        and self.canBuyRandomItems and self.canBuyRandomItems(player)==true
    if needsPolicy and not allowed then return {ok=false,message=Model.PaidBlocked} end
    local ok,result,replay=self:mutate(player,function(data)
        if action=="ackRetirements" then return Model.ackRetirements(data,id) end
        if self.canUse and not self.canUse(player) then
            local token=action=="useToken" and Catalog.byId[id]
            if not (token and (token.tokenKind=="xp" or token.tokenKind=="crate") and self.canUseResultToken and self.canUseResultToken(player)) then
                return false,"Return to the lobby to manage your inventory."
            end
        end
        if (action=="skipTutorial" or action=="finishTutorial") and id=="confirmed" then
            if action=="finishTutorial" and not Model.tutorialRewardsDone(data) then
                return false,"Finish the beginner duel and claim both rewards."
            end
            if data.tutorialEnded then return true,nil,true end
            data.tutorialEnded=true
            return true
        elseif action=="redeemPrestige" then
            local rank=self.savedPrestige and self.savedPrestige(player)
            if not rank then return false,"Waiting for progression to load." end
            local pack=PrestigePacks.byKey[id]
            if pack and not PrestigePacks.reached(rank,pack) and self.currentPrestige and PrestigePacks.reached(self.currentPrestige(player),pack) then
                return false,"Your rank is saving. Try again shortly."
            end
            return Model.redeemPrestige(data,id,rank)
        elseif action=="unlockPass" then return Model.unlockPass(data,id,allowed)
        elseif action=="claimPass" and id==Pass.Id then
            local rank=self.currentPrestige and self.currentPrestige(player)
            if not rank or not player:GetAttribute("ProgressionReady") then return false,"Waiting for progression." end
            return Model.claimPass(data,rank[Pass.XPField],allowed)
        elseif action=="claimQuest" then return Model.claimQuest(data,id,os.time())
        elseif action=="claimQuestSet" then return Model.claimQuestSet(data,id,os.time())
        elseif action=="ackQuests" and id=="auto" then return Quests.ack(data.quests)
        elseif action=="checkIn" then return Model.checkIn(data,id,os.time())
        elseif action=="spendShards" then return Model.spendShards(data,id,key)
        elseif action=="unlockPiece" then return Model.unlockPiece(data,id)
        elseif action=="useToken" then return Model.useToken(data,id,os.time(),allowed)
        elseif action=="equip" then return Model.equip(data,id)
        elseif action=="equipSet" then return Model.equipSet(data,id)
        elseif action=="favorite" then return Model.favorite(data,id)
        elseif (action=="musicMuted" or action=="soundEffectsMuted") and (id=="on" or id=="off") then
            data[action]=id=="on"; return true
        elseif action=="effects" and (id=="on" or id=="off") then
            data.reducedEffects=id=="on"; return true
        elseif openCount then
            if type(key)~="string" or #key>64 then return false,"Invalid request." end
            if not data.receipts[key] then
                if key~="open:"..(data.openSequence+1) then return false,"Opening expired." end
                if now-(r.lastOpen or -math.huge)<.15 then return false,"Please wait." end
            end
            local success,receipt,replay
            if openCount==1 then success,receipt,replay=Model.open(data,id,key,self.random:NextNumber(),allowed)
            else
                local rolls={};for _=1,openCount do table.insert(rolls,self.random:NextNumber()) end
                success,receipt,replay=Model.openMany(data,id,key,openCount,rolls,allowed)
            end
            if success and not replay then
                r.lastOpen=now
                if self.crateOpened then r.pendingCrateDisplay=openCount==1 and {receipt} or receipt end
            end
            return success,receipt,replay
        end
        return false,"Unknown inventory action."
    end)
    return {ok=ok,message=not ok and result or nil,profile=self:snapshot(player),dailyReward=ok and action=="checkIn" and result or nil,quest=ok and action=="claimQuest" and result or nil,
        redeemedPack=ok and action=="redeemPrestige" and not replay and id or nil,
        passReward=ok and action=="claimPass" and result or nil,
        questSet=ok and action=="claimQuestSet" and result or nil,receipt=ok and openCount==1 and result or nil,receipts=ok and openCount and openCount>1 and result or nil}
end
return Service
