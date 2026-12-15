local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local Ledger=require(script.Parent.PromoLedger)
local Service={}
Service.__index=Service

function Service:read()
    if not self.store then return self.memory end
    local options=Instance.new("DataStoreGetOptions")
    options.UseCache=false
    return self.store:GetAsync("stream",options) or Ledger.new()
end

-- A retry of the UpdateAsync callback must have no external side effects.
function Service:update(change)
    local accepted,message,selected
    local function transform(old)
        local state=old or Ledger.new()
        accepted,message,selected=change(state,os.time())
        return accepted and state or nil
    end
    local saved
    if self.store then saved=self.store:UpdateAsync("stream",transform)
    else saved=transform(self.memory) end
    if saved then self.cache=saved;self.cachedAt=os.clock() end
    return accepted,message,selected,saved
end

function Service:deliver(player,grant)
    local ok,result,replay=self.inventory:mutate(player,function(data)
        return Ledger.deliver(data,grant)
    end)
    if not ok then return false,result end
    -- Even if the acknowledgement times out, inventory is safely committed.
    local uid=tostring(player.UserId)
    pcall(function()
        self:update(function(state) return Ledger.ack(state,uid,grant.number) end)
    end)
    if replay then return true,"Previous reward already saved." end
    return true,("Received %d %s!"):format(grant.amount,grant.reward=="shards" and "Shards"
        or (grant.amount==1 and "Stream Crate" or "Stream Crates")),result
end

function Service:redeem(player,input)
    if type(input)~="string" or #input>40 then return false,"Enter a code." end
    local code=input:upper():gsub("[%s%-]","")
    if #code<7 or #code>18 or not code:match("^[A-Z2-9]+$") then return false,"Check the code and try again." end
    if not self.inventory:ready(player) then return false,"Wait for your inventory to finish loading." end
    local uid=tostring(player.UserId)
    -- Reject guesses locally. Only a fresh atomic update can authorize a claim.
    if not self.cache or os.clock()-self.cachedAt>=2 then
        self.cache=self:read();self.cachedAt=os.clock()
    end
    local pending=self.cache.pending[uid]
    if pending then
        local ok,why,receipt=self:deliver(player,pending)
        if not ok then return false,why end
        return true,why.." Check your code again.",pending.reward,receipt
    end
    local valid,why=Ledger.lookup(self.cache,uid,code,os.time())
    if not valid then return false,why end
    local ok,message,_,state=self:update(function(current,now)
        return Ledger.reserve(current,uid,code,now)
    end)
    if not ok then return false,message end
    local grant=state.pending[uid]
    local paid,result,receipt=self:deliver(player,grant)
    return paid,result,paid and grant.reward or nil,receipt
end

function Service:request(player,action,input)
    if action=="redeem" then
        local ok,message,reward,receipt=self:redeem(player,input)
        return {ok=ok,message=message,reward=reward,receipt=receipt}
    end
    if player.UserId~=Ledger.Owner then return {ok=false,message="Access denied."} end
    local ok,message,id,state=true,nil,nil,nil
    if action~="list" then
        if type(input)~="table" then return {ok=false,message="Invalid request."} end
        local entropy=Http:GenerateGUID(false):gsub("-","")
        ok,message,id,state=self:update(function(current,now)
            return Ledger.manage(current,player.UserId,action,input,now,entropy)
        end)
    end
    state=state or self:read()
    local now=os.time()
    return {ok=ok,message=message,id=id,presets=Ledger.view(state,now),now=now}
end

function Service:maintain()
    if not next(self.inventory.records) then return end
    local state=self:read()
    local now=os.time()
    for _,p in state.presets do
        if p.run and p.run.ends<=now then
            self:update(Ledger.expire)
            break
        end
    end
    -- One shared read per server, even when many players reconnect at once.
    for player in self.inventory.records do
        local grant=state.pending[tostring(player.UserId)]
        if grant and not self.busy[player] and self.inventory:ready(player) then
            self.busy[player]=true
            task.spawn(function()
                local ok,err=pcall(self.deliver,self,player,grant)
                if not ok then warn("Promo recovery delayed",err) end
                self.busy[player]=nil
            end)
        end
    end
end

function Service.new(inventory)
    local self=setmetatable({inventory=inventory,memory=Ledger.new(),busy={},last={},lastClaim={}},Service)
    if not Run:IsStudio() then
        self.store=game:GetService("DataStoreService"):GetDataStore("NOVA_StreamCodes_v1")
    end
    local remote=Instance.new("RemoteFunction")
    remote.Name="StreamCodes"
    remote.OnServerInvoke=function(player,action,input,...)
        if player.Parent~=Players or select("#",...)>0 or type(action)~="string" or #action>12
            or (action~="redeem" and player.UserId~=Ledger.Owner) then
            return {ok=false,message="Access denied."}
        end
        if not inventory.canUse(player) then return {ok=false,message="Return to the lobby."} end
        local now=os.clock()
        local cooldown=action=="redeem" and self.lastClaim or self.last
        if self.busy[player] or now<(cooldown[player] or 0) then return {ok=false,message="Please wait a moment."} end
        cooldown[player]=now+(action=="redeem" and 1.5 or .25)
        self.busy[player]=true
        local ok,result=pcall(self.request,self,player,action,input)
        self.busy[player]=nil
        if ok then return result end
        warn("Stream code request failed",result)
        return {ok=false,message="Save delayed. Check inventory or refresh before retrying."}
    end
    local function setup(player)
        player:SetAttribute("CanManageCodes",player.UserId==Ledger.Owner)
    end
    Players.PlayerAdded:Connect(setup)
    for _,player in Players:GetPlayers() do setup(player) end
    Players.PlayerRemoving:Connect(function(player) self.last[player]=nil;self.lastClaim[player]=nil end)
    remote.Parent=game.ReplicatedStorage.NOVA
    task.spawn(function()
        while not inventory.closing do
            task.wait(20)
            local ok,err=pcall(self.maintain,self)
            if not ok then warn("Stream code maintenance delayed",err) end
        end
    end)
    return self
end
return Service
