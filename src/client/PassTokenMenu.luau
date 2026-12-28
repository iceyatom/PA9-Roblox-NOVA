local Market=game:GetService("MarketplaceService")
local player=game.Players.LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local Pass=require(shared.BattlePass)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local C=W.colors
local Menu={};Menu.__index=Menu

local function caption(panel,name,y,h,text,size,color)
    local label=W.text(panel,name,28,y,564,h,text,size,color,Enum.Font.GothamBold)
    label.TextXAlignment=Enum.TextXAlignment.Center
    label.TextWrapped=true;label.TextTruncate=Enum.TextTruncate.None
    return label
end

local function enable(button,on)
    button.Active=on;button.Selectable=on;button.AutoButtonColor=on
    button.BackgroundColor3=on and C.purple or C.line
    button.TextTransparency=on and 0 or .2
end

function Menu.new(gui,close,odds,accept)
    local self=setmetatable({accept=accept,amount=0},Menu)
    local layer=W.box(gui,"PassTokens",0,0,0,0,C.ink,35)
    layer.Active=true;layer.Visible=false;layer.BackgroundTransparency=.08
    layer.Size=UDim2.fromScale(1,1);self.root=layer
    local panel=W.box(layer,"Panel",0,0,620,468,C.panel)
    Style.surface(panel,14)
    require(script.Parent.MobilePanel).attach(layer,panel)
    caption(panel,"Title",20,48,"Season Pass Unlock Token",32,C.white).Font=Enum.Font.GothamBlack
    self.balance=caption(panel,"Balance",75,42,"",26,C.mint)
    caption(panel,"Terms",124,60,"Spend one token for the active season’s premium track. Unused tokens carry over to future seasons.",19,C.white)
    caption(panel,"Disclosure",190,52,"Earn tiers with XP. Crates give random items. Check odds before buying or redeeming. Duplicates award Shards.",17,C.muted)
    for i,id in {"crate_season1","crate_mystic"} do
        local detail=Style.button(panel,"Odds"..i,28+(i-1)*288,255,276,42,i==1 and "Season 1 crate odds" or "Mystic crate odds",false)
        detail.Activated:Connect(function() odds(id) end)
    end
    self.status=caption(panel,"Status",310,42,"",17,W.rgb("ffdc86"))
    self.buy=Style.button(panel,"Buy",28,360,276,52,"",true)
    self.use=Style.button(panel,"Use",316,360,276,52,"",true)
    self.back=Style.button(panel,"Back",216,423,188,34,"Back",false)
    self.back.Activated:Connect(close)
    self.buy.Activated:Connect(function()
        if not self.buy.Active then return end
        self.confirm=false;self.buying=true;self.notice=nil;self:refresh()
        local ok,started,reason=pcall(function() return shared.BuyPassToken:InvokeServer() end)
        if not ok or not started then
            self.buying=false
            self.notice=ok and reason or "Reopen to check your token balance."
            self:refresh()
        end
    end)
    self.use.Activated:Connect(function()
        if not self.use.Active then return end
        if not self.confirm then self.confirm=true;self.notice=nil;self:refresh();return end
        self.confirm=false;self.spending=true;self:refresh()
        local ok,result=pcall(function() return shared.InventoryRequest:InvokeServer("unlockPass",Pass.Id) end)
        self.spending=false
        self.notice=ok and result and (result.ok and (Pass.Name.." premium unlocked!") or result.message)
            or "Reopen to check your unlock."
        if ok and result then self.accept(result.profile) end
        self:refresh()
    end)
    Market.PromptProductPurchaseFinished:Connect(function(uid,id,purchased)
        if uid~=player.UserId or id~=Pass.TokenProductId or not self.buying then return end
        -- Only inventory replication confirms delivery. Never grant from the prompt event.
        if not purchased then self.buying=false else self.notice="Waiting for Roblox to confirm delivery…" end
        self:refresh()
    end)
    return self
end

function Menu:update(amount,owned,ready,allowed)
    if self.buying and amount>self.amount then
        self.buying=false;self.notice="Token saved. Use it now or keep it for another season."
    end
    self.amount=amount;self.owned=owned;self.ready=ready;self.allowed=allowed
    self:refresh()
end

function Menu:refresh()
    local eligible=self.ready and self.allowed==true and not self.spending and not self.buying
    self.balance.Text=("Tokens owned  ·  %d"):format(self.amount)
    self.status.Text=self.allowed==false and "Paid rewards are unavailable in your region." or
        self.allowed==nil and "Checking paid reward availability…" or
        not self.ready and "Loading inventory…" or self.notice or
        self.confirm and ("Use one token for "..Pass.Name.." only?") or
        not Pass.Active and "No season is active. Your tokens will be saved." or
        self.owned and "Premium is active. New tokens will be saved for later." or
        (Pass.Name.." is active. Unlocking includes tiers already reached.")
    self.buy.Text=self.buying and "Waiting for purchase…" or
        "Buy 1 token · "..Pass.Price.." Robux"
    self.use.Text=self.spending and "Saving…" or not Pass.Active and "No active season" or
        self.owned and "Premium unlocked" or self.confirm and "Confirm · Use 1 token" or ("Use 1 for "..Pass.Name)
    enable(self.buy,eligible==true)
    enable(self.use,eligible==true and Pass.Active and not self.owned and self.amount>0)
end

function Menu:show(open)
    self.confirm=false
    if not self.buying then self.notice=nil end
    self.root.Visible=open
    self:refresh()
end
return Menu
