local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local shared=game.ReplicatedStorage.NOVA
local P=require(shared.Progression)
local Pass=require(shared.BattlePass)
local Info=require(shared.ProgressionInfo)
local Rewards=require(shared.XPRewards)
local Store=require(script.Parent.ProgressionStore)
local Service={}
Service.__index=Service

function Service.new()
    local self=setmetatable({records={},closing=false},Service)
    if not Run:IsStudio() then
        self.storage=Store.new(game:GetService("DataStoreService"):GetDataStore("NOVA_Progression_v1"),
            game:GetService("HttpService"):GenerateGUID(false))
    end
    self.remote=Instance.new("RemoteFunction")
    self.remote.Name="Prestige"
    self.remote.Parent=shared
    -- This remote accepts no XP, level, target player, or saved profile from clients.
    self.remote.OnServerInvoke=function(player)
        local r=self.records[player]
        if not r or os.clock()-(r.lastRequest or -math.huge)<1 then return "Please wait." end
        r.lastRequest=os.clock()
        if not self:ready(player) then return "Your progression is unavailable. Retrying…" end
        if self.canPrestige and not self.canPrestige(player) then return "Return to the lobby to prestige." end
        if not P.prestige(r.data) then return "Reach level 55 to prestige." end
        r.version+=1
        self:publish(player)
        task.spawn(function() self:save(player,false) end)
        local message=r.data.master and "Prestige Master unlocked!" or ("Prestige %d unlocked!"):format(r.data.prestige)
        return message,{prestige=r.data.prestige,master=r.data.master,level=r.data.level}
    end
    local viewed=Instance.new("RemoteEvent")
    viewed.Name="ProgressionViewed"
    viewed.OnServerEvent:Connect(function(player)
        if not self:ready(player) then return end
        local r=self.records[player]
        local position=Info.trackPosition(r.data)
        if r.data.lastViewedPrestige==position then return end
        r.data.lastViewedPrestige=position
        r.version+=1
    end)
    viewed.Parent=shared
    if Run:IsStudio() then
        -- Server Command Bar only: never replicated and never created in live games.
        local test=Instance.new("BindableFunction")
        test.Name="TestXP"
        test.OnInvoke=function(player,amount)
            assert(Run:IsStudio() and not self.storage,"Test XP is Studio-only")
            assert(typeof(player)=="Instance" and player:IsA("Player") and player.Parent==Players,"Pass a connected Player")
            assert(self:ready(player),"Wait for the player's progression to load")
            local r=self.records[player]
            if amount=="cap" then
                local remaining=0
                for level=r.data.level,P.cap(r.data)-1 do remaining+=P.cost(level) end
                amount=math.max(0,remaining-r.data.xp)
            end
            assert(type(amount)=="number" and amount==amount and amount>=0 and amount<=1000000000 and amount%1==0,
                "Use a nonnegative whole XP amount (up to 1 billion), or 'cap'")
            P.award(r.data,amount)
            r.version+=1
            self:publish(player)
            local result=table.clone(r.data)
            result.rank=P.label(r.data)
            result.granted=amount
            result.canPrestige=P.canPrestige(r.data)
            return result
        end
        test.Parent=script.Parent
    end
    task.spawn(function()
        while not self.closing do
            task.wait(30)
            for player,r in self.records do
                if not r.leaving then task.spawn(function()
                    if r.data then self:save(player,false) else self:load(player) end
                end) end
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
    return r~=nil and r.data~=nil and not r.leaving and (not self.storage or r.expires>os.time())
end

function Service:publish(player)
    local r=self.records[player]
    if not r or not r.data then return end
    local through=self.passClaimed and self.passClaimed(player)
    if through and self:ready(player) and P.applyPassBonus(r.data,through) then r.version+=1 end
    player:SetAttribute("BattlePassXP",r.data[Pass.XPField])
    player:SetAttribute("Level",r.data.level)
    player:SetAttribute("Prestige",r.data.prestige)
    player:SetAttribute("PrestigeMaster",r.data.master)
    player:SetAttribute("XP",r.data.xp)
    player:SetAttribute("TotalXP",r.data.totalXP)
    player:SetAttribute("LastViewedPrestige",r.data.lastViewedPrestige)
    player:SetAttribute("RankLabel",P.label(r.data))
    player:SetAttribute("ProgressionReady",self:ready(player))
    local stats=player:FindFirstChild("leaderstats")
    if not stats then stats=Instance.new("Folder"); stats.Name="leaderstats"; stats.Parent=player end
    for name,value in {Level=r.data.level,Prestige=r.data.prestige} do
        local stat=stats:FindFirstChild(name)
        if not stat then stat=Instance.new("IntValue"); stat.Name=name; stat.Parent=stats end
        stat.Value=value
    end
end

function Service:load(player)
    local r=self.records[player]
    if not r then r={version=0}; self.records[player]=r end
    if r.loading or r.data or r.leaving then return end
    r.loading=true
    player:SetAttribute("ProgressionStatus","Loading progression…")
    for attempt=1,3 do
        local profile=self.storage and self.storage:load(player.UserId) or nil
        if not self.storage then profile={data=P.new(),expires=math.huge} end
        if profile then r.data=profile.data; r.savedRank=table.clone(profile.data); r.expires=profile.expires; break end
        if r.leaving then break end
        if attempt<3 then task.wait(attempt*2) end
    end
    r.loading=false
    player:SetAttribute("ProgressionStatus",not r.data and "Retrying progression load. Challenges unlock when loaded."
        or self.storage and "Progression saved." or "Studio session progression")
    self:publish(player)
end

function Service:save(player,release)
    local r=self.records[player]
    if not r or not r.data or not self.storage or r.saving then return end
    r.saving=true
    local version=r.version
    local ok
    for attempt=1,3 do
        local candidate=table.clone(r.data)
        local profile={data=candidate,expires=r.expires}
        ok=self.storage:save(player.UserId,profile,release)
        if ok then
            r.savedRank=candidate
            r.expires=profile.expires
            break
        end
        if attempt<3 then task.wait(attempt*2) end
    end
    r.saving=false
    player:SetAttribute("ProgressionStatus",ok and (version==r.version and "Progression saved." or "Saving progression…")
        or "Retrying progression save")
    self:publish(player)
end

function Service:remove(player)
    local r=self.records[player]
    if not r or r.leaving then return end
    r.leaving=true
    while r.loading or r.saving do task.wait() end
    self:save(player,true)
    self.records[player]=nil
end

function Service:award(player,won,doubled,botLevel)
    if not self:ready(player) then return 0 end
    local r=self.records[player]
    local receipt=Rewards.apply(r.data,Rewards.items(won,doubled,botLevel))
    r.version+=1
    player:SetAttribute("ProgressionStatus",self.storage and "Saving progression…" or "Studio session progression")
    self:publish(player)
    return receipt.total,receipt
end

-- XP from outside a duel, such as claimed quests. Returns false until the profile can take it.
function Service:grant(player,amount,label)
    if not self:ready(player) then return false end
    local r=self.records[player]
    Rewards.apply(r.data,{{label=label,amount=amount}})
    r.version+=1
    player:SetAttribute("ProgressionStatus",self.storage and "Saving progression…" or "Studio session progression")
    self:publish(player)
    return true
end

function Service:savedRank(player)
    if not self:ready(player) then return nil end
    local r=self.records[player]
    return self.storage and r.savedRank or r.data
end

function Service:view(player)
    local r=self.records[player]
    return r and r.data and table.clone(r.data) or nil
end

return Service
