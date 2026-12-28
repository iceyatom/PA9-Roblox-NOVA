-- Robux deliveries commit through the leased inventory profile before a receipt is acknowledged.
-- Clients never name a reward: Roblox reports the developer product and the catalog decides the grant.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Market=game:GetService("MarketplaceService")
local Policy=game:GetService("PolicyService")
local Http=game:GetService("HttpService")
local shared=game.ReplicatedStorage.NOVA
local Shop=require(shared.ShopCatalog)
local Pass=require(shared.BattlePass)
assert(not Shop.byProductId[Pass.TokenProductId],"Pass token product overlaps a shop item")
local Model=require(shared.Inventory)
local Service={}
Service.__index=Service

function Service.new(inventory)
    local self=setmetatable({inventory=inventory,randomEligibility=setmetatable({},{__mode="k"})},Service)
    inventory.canBuyRandomItems=function(player) return self:canBuyRandomItems(player) end
    local function loadPolicy(player)
        for attempt=1,3 do
            if player.Parent~=Players or self:canBuyRandomItems(player)~=nil then return end
            task.wait(attempt*2)
        end
    end
    Players.PlayerAdded:Connect(loadPolicy)
    for _,player in Players:GetPlayers() do task.spawn(loadPolicy,player) end
    local exchange=Instance.new("RemoteFunction")
    exchange.Name="ShopChristmasExchange"
    local cooldown=setmetatable({},{__mode="k"})
    exchange.OnServerInvoke=function(player,id)
        if type(id)~="string" or not Shop.ChristmasCosts[id] then return false,"Invalid exchange." end
        if (cooldown[player] or 0)>os.clock() then return false,"Please wait before exchanging again." end
        cooldown[player]=os.clock()+1
        if not self:canBuyRandomItems(player) then return false,"Christmas crates unavailable." end
        return inventory:mutate(player,function(data) return Model.exchangeChristmas(data,id) end)
    end
    exchange.Parent=shared
    local request=Instance.new("RemoteFunction")
    request.Name="ShopRandomPrompt"
    request.OnServerInvoke=function(player,id)
        local product=type(id)=="string" and Shop.byId[id]
        if not product or not Shop.randomOffer(product) or product.productId==0 then return false end
        if (cooldown[player] or 0)>os.clock() then return false end
        cooldown[player]=os.clock()+1
        if not self:canBuyRandomItems(player) then return false end
        if player.Parent~=Players or not inventory:ready(player)
            or inventory.canUse and not inventory.canUse(player) then return false end
        local ok=pcall(Market.PromptProductPurchase,Market,player,product.productId)
        return ok
    end
    request.Parent=shared
    self.delivered=Instance.new("RemoteEvent")
    self.delivered.Name="ShopDelivered"; self.delivered.Parent=shared
    Market.ProcessReceipt=function(info) return self:process(info) end
    if Run:IsStudio() then
        -- Studio preview only: exercises offers before their developer products exist.
        -- Never created in live servers, where only ProcessReceipt can deliver.
        local test=Instance.new("RemoteFunction")
        test.Name="ShopStudioPurchase"; test.Parent=shared
        test.OnServerInvoke=function(player,id,...)
            if select("#",...)~=0 or type(id)~="string" or not Shop.byId[id] then return {ok=false,message="Invalid request."} end
            local product=Shop.byId[id]
            if Shop.randomOffer(product) and not self:canBuyRandomItems(player) then return {ok=false,message="Paid crates are unavailable."} end
            local ok,message=self:deliver(player,product,"studio:"..Http:GenerateGUID(false))
            return {ok=ok,message=not ok and message or nil}
        end
    end
    return self
end

function Service:canBuyRandomItems(player)
    local cached=self.randomEligibility[player]
    if cached~=nil then return cached end
    local ok,details=pcall(Policy.GetPolicyInfoForPlayerAsync,Policy,player)
    if not ok or type(details)~="table" or type(details.ArePaidRandomItemsRestricted)~="boolean" then return nil end
    local allowed=not details.ArePaidRandomItemsRestricted
    self.randomEligibility[player]=allowed
    player:SetAttribute("PaidRandomAllowed",allowed)
    return allowed
end

-- Roblox can redeliver receipts before the leased inventory has loaded on rejoin.
function Service:awaitInventory(player)
    local deadline=os.clock()+20
    while player.Parent==Players and not self.inventory:ready(player) and os.clock()<deadline do task.wait(.25) end
    return player.Parent==Players and self.inventory:ready(player)
end

-- Returns true only once the grant (or its earlier copy) is durably saved.
function Service:deliver(player,product,purchaseId)
    if not self:awaitInventory(player) then return false,"Waiting for inventory." end
    local ok,receipt,replay=self.inventory:mutate(player,function(data)
        return Model.purchase(data,product.id,purchaseId,os.time())
    end)
    if ok and not replay and player.Parent==Players then self.delivered:FireClient(player,receipt) end
    return ok,receipt
end

function Service:process(info)
    local player=Players:GetPlayerByUserId(info.PlayerId)
    if info.ProductId==Pass.TokenProductId then
        if not player or not self:awaitInventory(player) then return Enum.ProductPurchaseDecision.NotProcessedYet end
        -- A confirmed payment always credits its token, including delayed receipts after a
        -- season or policy change. A locked token cannot be redeemed until eligibility returns.
        local ok=self.inventory:mutate(player,function(data)
            return Model.creditPassToken(data,info.PurchaseId)
        end)
        return ok and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
    end
    local product=Shop.byProductId[info.ProductId]
    if not product and Run:IsStudio() then warn(("[NOVA] Receipt for unknown developer product %s"):format(tostring(info.ProductId))) end
    -- Never acknowledge a paid random receipt until eligibility and durable delivery are confirmed.
    if not player or not product then return Enum.ProductPurchaseDecision.NotProcessedYet end
    if Shop.randomOffer(product) and not self:canBuyRandomItems(player) then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    local ok=self:deliver(player,product,tostring(info.PurchaseId))
    return ok and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
end

return Service
