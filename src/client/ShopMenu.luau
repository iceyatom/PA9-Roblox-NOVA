-- Robux item shop for the 3D lobby. Offers and prices come from ShopCatalog; Roblox's purchase prompt
-- charges the player and the server delivers through ShopService. Nothing here can grant an item.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Gui=game:GetService("GuiService")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Market=game:GetService("MarketplaceService")
local Content=game:GetService("ContentProvider")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local Shop=require(shared.ShopCatalog)
local Art=require(shared.ShopArt)
local Season=require(shared.SeasonOne)
local Catalog=require(shared.InventoryCatalog)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local MobilePanel=require(script.Parent.MobilePanel)
local mobile=UIS.TouchEnabled
local Reveal=require(script.Parent.ShopReveal)
local C=W.colors
local robux=utf8.char(0xE002) -- Roblox's built-in Robux glyph
local crateHighlights={
    shards_8500={tag="Best Value",interval=4,delay=1.2},
    crates_50={tag="Popular",interval=8,delay=3.4},
    crates_100={tag="Best Value",interval=4,delay=1.2},
    christmas_10={tag="Best Value",interval=4,delay=1.2},
}
local glintStart=UDim2.fromScale(-.58,0)
local Menu={}; Menu.__index=Menu
local function gamepad() return UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" end
local function rect(object,x,y,w,h) object.Position=UDim2.fromOffset(x,y); object.Size=UDim2.fromOffset(w,h) end
local function icon(parent,image,x,y,size,z)
    local sprite=Instance.new("ImageLabel")
    sprite.Name="Sprite"; sprite.BackgroundTransparency=1; sprite.Image=image; sprite.ScaleType=Enum.ScaleType.Fit
    sprite.Position=UDim2.fromOffset(x,y); sprite.Size=UDim2.fromOffset(size,size); sprite.ZIndex=z or 3; sprite.Parent=parent
    return sprite
end
local function wrapped(parent,name,x,y,w,h,text,size,color,font)
    local label=W.text(parent,name,x,y,w,h,text,size,color,font or Enum.Font.GothamBold)
    label.TextWrapped=true; label.TextTruncate=Enum.TextTruncate.None
    return label
end
-- Preserve regional prices on existing offers and omit comparisons to global list prices.
local prices={}
local function offerForPlayer(product)
    if not product.productId or product.productId==0 or Run:IsStudio() then return product end
    local copy=table.clone(product)
    copy.price=prices[product.productId]
    if copy.price~=product.price then copy.listPrice=nil end
    return copy
end
function Menu:fetchPrices(section)
    if Run:IsStudio() or self.loadingPrices==section then return end
    self.loadingPrices=section
    task.defer(function()
        local changed=false
        for _,offer in section.products do
            local id=offer.productId
            if id>0 and not prices[id] then
                local ok,info=pcall(Market.GetProductInfoAsync,Market,id,Enum.InfoType.Product)
                if ok and info and type(info.PriceInRobux)=="number" then prices[id]=info.PriceInRobux end
                changed=true
            end
        end
        if self.loadingPrices==section then self.loadingPrices=nil end
        if changed and self.opened and Shop.sections[self.section]==section then self:refresh() end
    end)
end
local function sectionArt(section) return section.icon or Art[section.id] end
local function oddsLine(section)
    local crate=Catalog.byId[section.crateId]
    if not crate or not crate.rewards then return "" end
    local parts={}
    for _,row in Catalog.crateOdds(crate).rarities do
        local percent=("%.2f"):format(row.percent):gsub("0+$",""):gsub("%.$","")
        table.insert(parts,("%s %s%%"):format(row.rarity,percent))
    end
    return "Drop chances: "..table.concat(parts," · ")
end

-- links: profile() returns the inventory menu's latest profile; crates() and contents() open the inventory.
function Menu.new(playerGui,clear,beforeOpen,links)
    local self=setmetatable({clear=clear,beforeOpen=beforeOpen,links=links or {},section=1,available=true,opened=false,
        cards={},buttons={},chips={},bundleEffects={}},Menu)
    local gui=Instance.new("ScreenGui"); gui.Name="NOVAShop"; gui.ResetOnSpawn=false; gui.DisplayOrder=8
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.Parent=playerGui; self.gui=gui
    local launcher=W.button(gui,"ShopButton",16,176,220,72,"",false); self.launcher=launcher
    launcher.BackgroundColor3=C.panel; W.stroke(launcher,C.line)
    Style.round(launcher,10)
    icon(launcher,Art.shop,8,8,56)
    W.text(launcher,"Label",76,0,136,72,"Shop",26,C.white,Enum.Font.GothamBlack)
    self.launcherScale=Instance.new("UIScale"); self.launcherScale.Parent=launcher
    local launcherStroke=launcher:FindFirstChildOfClass("UIStroke")
    launcher.MouseEnter:Connect(function() launcherStroke.Color=C.purple end)
    launcher.MouseLeave:Connect(function() launcherStroke.Color=C.line end)
    -- Running token timers stay visible in the lobby while the shop is closed.
    local chipRow=W.box(gui,"ActiveTokens",0,0,220,30); self.chipRow=chipRow
    self.chipScale=Instance.new("UIScale"); self.chipScale.Parent=chipRow
    for index,kind in {"xp","crate"} do
        local chip=W.box(chipRow,"Token_"..kind,(index-1)*112,0,108,30,C.panel)
        Style.surface(chip,8); chip.Visible=false
        icon(chip,Art[kind],5,3,24)
        local label=W.text(chip,"Remaining",34,0,70,30,"",14,C.mint,Enum.Font.GothamBold)
        self.chips[kind]={frame=chip,label=label}
    end
    local overlay=Instance.new("ScrollingFrame"); overlay.Name="ShopOverlay"; overlay.ZIndex=20
    overlay.Size=UDim2.fromScale(1,1); overlay.BackgroundColor3=C.ink; overlay.BackgroundTransparency=.12
    overlay.BorderSizePixel=0; overlay.ScrollBarThickness=4; overlay.ScrollBarImageColor3=C.purple
    overlay.CanvasSize=UDim2.fromOffset(0,0); overlay.ScrollingDirection=Enum.ScrollingDirection.Y
    overlay.Active=true; overlay.Visible=false; overlay.Parent=gui; self.overlay=overlay
    local origin=W.box(overlay,"Origin",0,0,0,0); origin.Position=UDim2.fromScale(.5,.5); self.origin=origin
    self.fit=Instance.new("UIScale"); self.fit.Parent=origin
    local panel=W.box(origin,"Panel",-520,-325,1040,650,C.panel); self.panel=panel; panel.Active=true
    self.pop=Instance.new("UIScale"); self.pop.Parent=panel
    Style.surface(panel,12)
    if mobile then MobilePanel.disableScroll(overlay) end
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:resize() end)
    self.headerIcon=icon(panel,Art.shop,18,10,62)
    self.title=W.text(panel,"Title",94,21,510,39,"Item shop",29,C.white,Enum.Font.GothamBlack)
    self.close=Style.button(panel,"Close",954,24,62,40,"×",false); self.close.TextSize=26
    self.tabs={}
    for i,section in Shop.sections do
        local tab=Style.button(panel,"Tab_"..section.id,24+(i-1)*333,92,325,44,"",false)
        icon(tab,sectionArt(section),8,6,32)
        local label=W.text(tab,"Label",48,0,270,44,section.name,18,C.white,Enum.Font.GothamBold)
        label.TextScaled=true
        local limit=Instance.new("UITextSizeConstraint"); limit.MinTextSize=11; limit.MaxTextSize=18; limit.Parent=label
        tab.Activated:Connect(function() self:setSection(i) end); self.tabs[i]=tab
    end
    local info=W.box(panel,"Info",24,152,992,58,C.ink); self.info=info
    Style.surface(info,10)
    self.blurb=wrapped(info,"Blurb",16,6,620,46,"",14,C.muted)
    self.state=W.text(info,"State",660,0,316,58,"",16,C.muted,Enum.Font.GothamBold)
    local stateLimit=Instance.new("UITextSizeConstraint")
    stateLimit.MaxTextSize=16
    stateLimit.Parent=self.state
    self.state.TextXAlignment=Enum.TextXAlignment.Right
    self.contentsButton=Style.button(info,"ViewContents",806,9,170,40,"View contents",false)
    self.exchangeButton=Style.button(info,"Exchange",580,9,116,40,"Exchange",false)
    self.exchangeButton.TextSize=15
    self.exchangeButton.Activated:Connect(function()
        if self.pending or self.confirmation or self.reveal.active or self.restricted~=false
            or Shop.sections[self.section].id~="christmas" then return end
        self.exchange=not self.exchange
        self.message=nil
        self:refresh()
    end)
    self.contentsButton.TextSize=15
    self.contentsButton.Activated:Connect(function()
        if self.reveal.active or self.confirmation then return end
        if Shop.sections[self.section].id=="shards" then
            self.buyShards=not self.buyShards
            self.message=nil
            self:resize()
        elseif self.links.contents then self.links.contents(Shop.sections[self.section].crateId or Season.id) end
    end)
    self.offers=W.box(panel,"Offers",24,224,992,372)
    self.status=W.text(panel,"Status",24,622,992,20,"",14,C.muted,Enum.Font.GothamBold)
    self.reveal=Reveal.new(panel,function()
        self:refresh(); Gui.SelectedObject=gamepad() and self.close or nil
    end,self.links.crates and function(id) self.links.crates(id) end or nil)
    launcher.Activated:Connect(function() self:setOpen(not self.opened) end)
    self.close.Activated:Connect(function() self:setOpen(false) end)
    Gui.MenuOpened:Connect(function() self:setOpen(false) end)
    Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function()
        if not self.opened or not Gui.SelectedObject then return end
        local boundary=self.confirmation or (self.reveal.active and self.reveal.overlay or self.overlay)
        if boundary and not Gui.SelectedObject:IsDescendantOf(boundary) then
            if self.confirmation then Gui.SelectedObject=self.confirmation.Panel.Cancel;return end
            local done=self.reveal.active and boundary:FindFirstChild("Continue")
            if self.reveal.active then Gui.SelectedObject=done and done.Visible and done or nil
            else Gui.SelectedObject=self.close end
        end
    end)
    shared:WaitForChild("InventoryState").OnClientEvent:Connect(function(profile)
        if not self.latest or profile.version>=self.latest.version then self.latest=profile end
        self:refresh()
    end)
    shared:WaitForChild("ShopDelivered").OnClientEvent:Connect(function(receipt) self:delivered(receipt) end)
    Market.PromptProductPurchaseFinished:Connect(function(userId,productId,purchased)
        local pending=self.pending
        if userId~=player.UserId or not pending or not Shop.byId[pending.id] or Shop.byId[pending.id].productId~=productId then return end
        if purchased then pending.state="delivering"; pending.started=os.clock() else self.pending=nil end
        self:refresh()
    end)
    CAS:BindActionAtPriority("NOVA_ShopClose",function(_,state)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then
            if self.confirmation then self:cancelConfirmation()
            elseif self.reveal.active then
                -- The celebration can be skipped once its buttons are showing.
                local done=self.reveal.overlay and self.reveal.overlay:FindFirstChild("Continue")
                if done and done.Visible then self.reveal:hide(); self:refresh(); Gui.SelectedObject=gamepad() and self.close or nil end
            else self:setOpen(false) end
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.Escape,Enum.KeyCode.ButtonB)
    CAS:BindActionAtPriority("NOVA_ShopTabs",function(_,state,input)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin and not self.reveal.active and not self.confirmation then
            self:setSection((self.section-1+(input.KeyCode==Enum.KeyCode.ButtonR1 and 1 or -1))%#self.tabs+1)
            Gui.SelectedObject=self.tabs[self.section]
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1)
    local elapsed=0
    Run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed>=.25 then elapsed=0; self:tick() end
    end)
    player:GetAttributeChangedSignal("PaidRandomAllowed"):Connect(function() self:checkPolicy() end)
    self:checkPolicy()
    self:resize()
    return self
end

-- The freshest profile either this menu or the inventory menu has received.
function Menu:profile()
    local mine,theirs=self.latest,self.links.profile and self.links.profile() or nil
    local profile=mine and theirs and (mine.version>=theirs.version and mine or theirs) or mine or theirs
    return profile and profile.data,profile
end

-- Paid random items (crates) must be hidden where local rules restrict them.
function Menu:checkPolicy()
    local allowed=player:GetAttribute("PaidRandomAllowed")
    self.policyFailed=allowed==nil
    self.restricted=allowed~=true
    self:refresh()
end

function Menu:offerState(product,profile)
    local pending=self.pending
    if pending and pending.id==product.id then return pending.state=="exchange" and "Trading…" or pending.state=="delivering" and "Delivering…" or "Purchasing…",false end
    if Shop.randomOffer(product) and self.restricted~=false then
        return self.restricted==nil and "Checking…" or "Unavailable",false
    end
    local test=Run:IsStudio() and product.productId==0
        and shared:FindFirstChild("ShopStudioPurchase")
    if product.productId==0 and not test then return "Coming soon",false end
    if not profile or not profile.ready then return "Loading…",false end
    if product.shardCost then
        if profile.data.shards<product.shardCost then return "Need more",false end
        if product.id~=Shop.KeyId and not Catalog.byId[product.id] then return "Unavailable",false end
        return "Redeem",not pending and not self.reveal.active and not self.confirmation
    end
    if product.productId and product.productId>0 and not self.exchange and not product.price then return "Price unavailable",false end
    if product.shards and profile.data.shards+product.shards>Shop.ShardLimit then return "Wallet full",false end
    if self.exchange then
        local cost=Shop.ChristmasCosts[product.id]
        if not cost or (profile.data.owned[Season.id] or 0)<cost then return "Need more",false end
        return "Exchange",pending==nil and not self.reveal.active and not self.confirmation
    end
    return test and "Test purchase" or "Buy",pending==nil and not self.reveal.active and not self.confirmation
end

function Menu:closeConfirmation()
    local root=self.confirmation
    if self.promo then self.overlay.Visible=self.opened end
    self.promo=nil;self.confirmation=nil;self.confirmProduct=nil
    if root then root:Destroy() end
end
function Menu:cancelConfirmation()
    if self.promo then self:setOpen(false);return end
    local product=self.confirmProduct
    self:closeConfirmation();self:refresh()
    if gamepad() then
        local target=self.close
        for _,button in self.buttons do if button:GetAttribute("ProductId")==product and button.Selectable then target=button;break end end
        Gui.SelectedObject=target
    end
end
function Menu:buy(product)
    if not self.opened or not self.available or self.confirmation then return end
    local _,profile=self:profile()
    local _,active=self:offerState(product,profile)
    if not active then return end
    local root=W.box(self.gui,"PurchaseConfirmation",0,0,0,0,C.ink,40)
    root.Size=UDim2.fromScale(1,1);root.BackgroundTransparency=.18;root.Active=true
    self.confirmation=root;self.confirmProduct=product.id
    local panel=W.box(root,"Panel",0,0,580,420,C.panel)
    panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5);panel.Active=true;Style.surface(panel,14)
    local scale=Instance.new("UIScale");scale.Parent=panel
    local function resize() scale.Scale=math.max(.01,math.min(1.15,(root.AbsoluteSize.X-24)/580,(root.AbsoluteSize.Y-24)/420)) end
    local connection=root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    root.Destroying:Once(function() connection:Disconnect() end);resize()
    local cost=self.exchange and Shop.ChristmasCosts[product.id]
    local sequence=product.shardCost and profile.data.shardSequence+1
    local title=W.text(panel,"Title",24,18,532,34,product.shardCost and "REDEEM SHARDS" or cost and "CONFIRM EXCHANGE" or "CONFIRM PURCHASE",25,C.white,Enum.Font.GothamBlack);title.TextXAlignment=Enum.TextXAlignment.Center
    icon(panel,product.icon or sectionArt(Shop.sectionById[product.section]),246,65,88)
    local description=product.shardCost and (product.name.." · "..product.detail)
        or product.shards and (Shop.commas(product.shards).." Shards")
        or product.quantity and (Shop.commas(product.quantity).." "..Shop.sectionById[product.section].unit..(product.quantity==1 and "" or "s"))
        or (product.minutes.." minutes of "..Shop.sectionById[product.section].name)
    local summary=wrapped(panel,"Summary",24,163,532,56,description,26,C.white,Enum.Font.GothamBold);summary.TextXAlignment=Enum.TextXAlignment.Center
    local price=W.text(panel,"Price",24,223,532,38,product.shardCost and ("Spend "..Shop.commas(product.shardCost).." Shards") or cost and ("Spend %d Season 1 crates"):format(cost) or robux.." "..Shop.commas(product.price).." Robux",26,C.mint,Enum.Font.GothamBlack);price.TextXAlignment=Enum.TextXAlignment.Center
    local test=Run:IsStudio() and product.productId==0
    local note=test and "Studio test purchase — no Robux will be charged." or "Confirm to continue to Roblox’s purchase prompt."
    if cost then note="This trade is final. No Robux will be charged." end
    if product.shardCost then
        note=product.id==Shop.KeyId and "In Collections, choose a missing crate item from a set you’ve started. One key unlocks one piece."
            or "Stored in Class setup. Activate your token there when you’re ready to start the timer."
        note..="\nBalance after exchange • "..Shop.commas(profile.data.shards-product.shardCost).." Shards"
    end
    if product.quantity then
        note="Each crate gives one random item. Duplicate cosmetics award Shards. Cancel to review Items & odds."..(cost and " This trade is final." or "")
    elseif Shop.randomOffer(product) then
        note="Doubles Season 1 crates on a winning roll. Drop odds stay the same. Cancel to review Items & odds."
    end
    if product.minutes then note..=" Boost time starts immediately and adds to any active time." end
    local detail=wrapped(panel,"Detail",28,272,524,64,note,16,C.muted);detail.TextXAlignment=Enum.TextXAlignment.Center
    local cancel=Style.button(panel,"Cancel",24,354,260,44,"Cancel",false)
    local confirm=Style.button(panel,"Confirm",296,354,260,44,"Confirm",true)
    cancel.Activated:Connect(function() if self.confirmation==root then self:cancelConfirmation() end end)
    confirm.Activated:Connect(function()
        if self.confirmation~=root then return end
        confirm.Active=false;self:closeConfirmation()
        if product.shardCost then self:redeem(product,sequence) elseif cost then self:trade(product) else self:purchase(product) end
    end)
    cancel.NextSelectionRight=confirm;confirm.NextSelectionLeft=cancel
    self:refresh()
    if gamepad() then Gui.SelectedObject=cancel end
end
function Menu:redeem(product,sequence)
    if self.pending then return end
    self.pending={id=product.id,state="exchange",started=os.clock()}
    self.message=nil
    self:refresh()
    local ok,result=pcall(function() return shared.InventoryRequest:InvokeServer("spendShards",product.id,sequence) end)
    self.pending=nil
    if ok and result.ok then
        if not self.latest or self.latest.version<=result.profile.version then self.latest=result.profile end
        local key=product.id==Shop.KeyId
        if self.opened then
            self.overlay.CanvasPosition=Vector2.zero
            self.reveal:show({productId=product.id},{product=product,title="REDEMPTION COMPLETE",image=product.icon,
                headline=key and product.name or product.name.." · "..product.detail,
                note=key and "Select a missing piece in Collections." or "Activate your token in Class setup."})
        end
    else
        self.message=ok and result.message or "Check your inventory before trying again."
    end
    self:refresh()
end
function Menu:trade(product)
    if self.pending or not self.exchange then return end
    self.pending={id=product.id,state="exchange",started=os.clock()}
    self.message=nil
    self:refresh()
    local ok,saved,result=pcall(function() return shared.ShopChristmasExchange:InvokeServer(product.id) end)
    self.pending=nil
    if ok and saved then self:delivered(result);return end
    self.message=ok and result or "Could not confirm exchange. Check your inventory."
    self:refresh()
end

function Menu:purchase(product)
    if not self.opened or not self.available then return end
    local _,profile=self:profile()
    local _,active=self:offerState(product,profile)
    if not active then return end
    self.pending={id=product.id,state="prompt",started=os.clock()}; self.message=nil
    self:refresh()
    local test=Run:IsStudio() and product.productId==0
    if not test and Shop.randomOffer(product) then
        task.spawn(function()
            local ok,accepted=pcall(function() return shared.ShopRandomPrompt:InvokeServer(product.id) end)
            if ok and accepted then return end
            if not self.pending or self.pending.id~=product.id then return end
            self.pending=nil;self.message="Paid crate offers are unavailable right now.";self:refresh()
        end)
        return
    end
    if not test then
        local ok=pcall(function() Market:PromptProductPurchase(player,product.productId) end)
        if not ok then self.pending=nil; self.message="Could not open the purchase prompt. Please try again."; self:refresh() end
        return
    end
    task.spawn(function()
        local ok,response=pcall(function() return shared.ShopStudioPurchase:InvokeServer(product.id) end)
        if ok and response.ok then return end -- ShopDelivered already cleared the pending purchase
        if self.pending and self.pending.id==product.id then self.pending=nil end
        self.message=ok and response.message or "Connection interrupted. Please try again."
        self:refresh()
    end)
end

function Menu:delivered(receipt)
    if type(receipt)~="table" or not Shop.byId[receipt.productId] then return end
    self:closeConfirmation()
    self.pending=nil; self.message=nil
    self.delivery=receipt
    if self.opened then self:showDelivery() elseif self.available then self:setOpen(true) end
    self:refresh()
end

function Menu:showDelivery()
    local receipt=self.delivery
    if not receipt then return end
    self.delivery=nil
    self.overlay.CanvasPosition=Vector2.zero
    local section=table.find(Shop.sections,Shop.sectionById[Shop.byId[receipt.productId].section])
    if section and section~=self.section then self.exchange=false; self.section=section; self:resize() end
    self.reveal:show(receipt,receipt.exchange and {title="EXCHANGE COMPLETE"} or nil)
end

function Menu:tick()
    local now=workspace:GetServerTimeNow()
    local data=self:profile()
    local pending=self.pending
    if pending and os.clock()-pending.started>(pending.state=="delivering" and 45 or 300) then
        self.message=pending.state=="delivering" and "Roblox is still confirming your purchase. It will be delivered automatically." or nil
        self.pending=nil; self:refresh()
    end
    local shown=0
    for _,kind in {"xp","crate"} do
        local chip=self.chips[kind]
        local left=data and data.boosts and (data.boosts[kind] or 0)-now or 0
        chip.frame.Visible=left>0
        if left>0 then
            chip.frame.Position=self.stackBoosts and UDim2.fromOffset(0,shown*34) or UDim2.fromOffset(shown*112,0)
            shown+=1
            chip.label.Text=Shop.clock(left)
        end
    end
    if not self.opened then return end
    local animate=not self.reveal.active and not self.confirmation and player:GetAttribute("ReducedEffects")~=true
    for _,effect in self.bundleEffects do
        if not animate then
            if effect.strip.Visible then
                effect.sweep:Cancel();effect.strip.Visible=false
                effect.pop:Cancel();effect.settle:Cancel();effect.scale.Scale=1
            end
        elseif now>=effect.next then
            effect.next=now+effect.interval
            effect.strip.Position=glintStart;effect.strip.Visible=true
            effect.sweep:Play();effect.pop:Play()
        end
    end
    self.reveal:tick(now)
    local section=Shop.sections[self.section]
    if section.id=="shards" then
        self.state.Text=Shop.commas(data and data.shards or 0).." SHARDS"
        self.state.TextColor3=C.mint
    elseif section.crateId~=nil then
        self.state.Text=("OWNED  ×%s"):format(Shop.commas(data and data.owned[section.crateId] or 0))
        self.state.TextColor3=C.white
    else
        local left=data and data.boosts and (data.boosts[section.id] or 0)-now or 0
        self.state.Text=left>0 and ("%s LEFT"):format(Shop.clock(left)) or "NO TOKEN ACTIVE"
        self.state.TextColor3=left>0 and C.mint or C.muted
    end
end

function Menu:resize()
    if not self.status then return end
    local width,height=self.overlay.AbsoluteSize.X,self.overlay.AbsoluteSize.Y
    if width<1 or height<1 then return end
    if self.lastWidth and math.abs(width-self.lastWidth)>1 and self.reveal.active then self.reveal:hide() end
    self.lastWidth=width
    local launcherScale=math.min(1,math.max(.5,(self.gui.AbsoluteSize.X-32)/220))
    self.launcherScale.Scale=launcherScale; self.chipScale.Scale=launcherScale
    local compact=not mobile and (width<1000 or height<560)
    local panelWidth=compact and math.min(720,math.max(340,width-24)) or 1040
    local inner=panelWidth-48
    self.compact=compact; self.inner=inner
    self.title.TextSize=compact and 24 or 29
    rect(self.title,compact and 78 or 94,compact and 22 or 21,compact and panelWidth-170 or 510,39)
    rect(self.headerIcon,compact and 20 or 18,compact and 16 or 10,compact and 48 or 62,compact and 48 or 62)
    rect(self.close,panelWidth-86,24,62,40)
    local split=compact and inner<620
    local columns=split and 3 or #self.tabs
    local tabWidth=(inner-(columns-1)*8)/columns
    for i,tab in self.tabs do
        rect(tab,24+((i-1)%columns)*(tabWidth+8),split and 78+math.floor((i-1)/columns)*36 or 92,tabWidth,split and 32 or 44)
        local narrow=split or tabWidth<190
        tab.Sprite.Visible=not narrow
        rect(tab.Label,narrow and 4 or 48,0,narrow and tabWidth-8 or tabWidth-56,split and 32 or 44)
        tab.Label.TextXAlignment=narrow and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    end
    local crates=Shop.sections[self.section].crateId~=nil or Shop.sections[self.section].id=="crate"
    local festive=Shop.sections[self.section].id=="christmas"
    local shards=Shop.sections[self.section].id=="shards"
    local infoHeight=compact and (festive and 176 or crates and 132 or 96) or 58
    rect(self.info,24,152,inner,infoHeight)
    if compact then
        rect(self.blurb,14,8,inner-28,crates and 76 or 52)
        rect(self.state,14,infoHeight-36,inner-((crates or shards) and 190 or 28),28)
        rect(self.exchangeButton,14,88,inner-28,36)
        rect(self.contentsButton,inner-170,infoHeight-42,156,34)
        self.blurb.TextSize=13; self.state.TextSize=15
        self.state.TextXAlignment=Enum.TextXAlignment.Left
    else
        rect(self.exchangeButton,580,9,116,40)
        rect(self.blurb,16,6,(crates or shards) and 560 or 640,46)
        rect(self.state,festive and 704 or (crates or shards) and 590 or 660,0,festive and 86 or (crates or shards) and 200 or 316,58)
        rect(self.contentsButton,806,9,170,40)
        self.blurb.TextSize=crates and 13 or 14; self.state.TextSize=16
        self.state.TextXAlignment=Enum.TextXAlignment.Right
    end
    self.state.TextScaled=festive and not compact or shards and compact
    self.state.TextWrapped=false
    local count=shards and not self.buyShards and #Shop.redemptions or #Shop.sections[self.section].products
    local offersY=152+infoHeight+(compact and 12 or 14)
    local offersHeight=compact and count*110-10 or 372
    rect(self.offers,24,offersY,inner,offersHeight)
    local statusY=compact and offersY+offersHeight+12 or 622
    rect(self.status,24,statusY,inner,compact and 34 or 20)
    self.status.TextWrapped=compact; self.status.TextYAlignment=compact and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
    local panelHeight=compact and statusY+48 or 650
    self.panel.Size=UDim2.fromOffset(panelWidth,panelHeight)
    self.fit.Scale=mobile and MobilePanel.fit(self.overlay.AbsoluteSize,panelWidth,panelHeight)
        or compact and math.min(1,(width-24)/panelWidth) or math.max(.01,math.min(1.3,(width-48)/1040,(height-48)/650))
    self.overlay.ScrollingEnabled=compact
    self.overlay.CanvasSize=compact and UDim2.fromOffset(0,panelHeight*self.fit.Scale+24) or UDim2.fromOffset(0,0)
    self.origin.Position=compact and UDim2.new(.5,0,0,12) or UDim2.fromScale(.5,.5)
    self.panel.Position=UDim2.fromOffset(-panelWidth/2,compact and 0 or -325)
    self:refresh()
end

function Menu:setSection(index)
    if self.confirmation or self.reveal.active or index==self.section then return end
    self.exchange=false
    self.buyShards=false
    self.section=index; self.message=nil
    self:fetchPrices(Shop.sections[index])
    if self.compact then self.overlay.CanvasPosition=Vector2.zero end
    self:resize()
end

-- Old price struck through beside the sale price, grouped so both stay centred or right-aligned.
-- only: "sale" or "list" draws just that price (narrow rows split them across two lines).
local function priceRow(card,product,x,y,w,h,alignment,large,only)
    local row=W.box(card,only=="list" and "ListPriceRow" or "Price",x,y,w,h)
    local layout=Instance.new("UIListLayout")
    layout.FillDirection=Enum.FillDirection.Horizontal; layout.HorizontalAlignment=alignment
    layout.VerticalAlignment=Enum.VerticalAlignment.Center; layout.SortOrder=Enum.SortOrder.LayoutOrder
    layout.Padding=UDim.new(0,large and 12 or 8); layout.Parent=row
    local function price(name,amount,size,color,font,order)
        local label=W.text(row,name,0,0,0,h,amount and robux.." "..Shop.commas(amount) or "…",size,color,font)
        label.AutomaticSize=Enum.AutomaticSize.X; label.TextTruncate=Enum.TextTruncate.None; label.LayoutOrder=order
        return label
    end
    if product.listPrice and only~="sale" then
        local old=price("ListPrice",product.listPrice,large and 17 or 14,C.muted,Enum.Font.GothamBold,1)
        local strike=W.box(old,"Strike",0,0,0,2,C.red,4)
        strike.AnchorPoint=Vector2.new(0,.5); strike.Position=UDim2.new(0,-2,.5,0); strike.Size=UDim2.new(1,4,0,2)
    end
    if only~="list" then price("SalePrice",product.price,large and 28 or 20,C.white,Enum.Font.GothamBlack,2) end
    return row
end
local function savingsBadge(card,product,x,y,small)
    local savings=Shop.savings(product)
    if savings<=0 then return end
    local width=small and 54 or 96
    local badge=W.box(card,"Savings",x,y,width,24,C.mint,4); Style.round(badge,6)
    local label=W.text(badge,"Label",0,0,width,24,(small and "-%d%%" or "SAVE %d%%"):format(savings),13,C.ink,Enum.Font.GothamBlack)
    label.TextXAlignment=Enum.TextXAlignment.Center
end
local function bundleBadge(card,highlight,compact)
    local width=compact and 82 or 92
    local height=compact and 20 or 24
    local badge=W.box(card,"BundleBadge",0,0,width,height,W.rgb("cf3047"),7)
    badge.AnchorPoint=Vector2.new(.5,.5)
    badge.Position=UDim2.new(1,compact and -33 or -31,0,compact and 3 or 4)
    badge.Rotation=14
    Style.round(badge,6)
    local label=W.text(badge,"Label",3,0,width-6,height,highlight.tag,14,C.white,Enum.Font.GothamBlack)
    label.TextXAlignment=Enum.TextXAlignment.Center
    label.TextScaled=true
    local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=10;limit.MaxTextSize=14;limit.Parent=label
    local scale=Instance.new("UIScale")
    scale.Name="PopScale";scale.Parent=badge
    return scale
end
local function bundleAnimation(card,highlight,compact)
    local scale=bundleBadge(card,highlight,compact)
    local layer=W.box(card,"Glint",0,0,0,0,nil,2)
    layer.Size=UDim2.fromScale(1,1);layer.ClipsDescendants=true
    Style.round(layer,10)
    local strip=W.box(layer,"Sweep",0,0,0,0,W.rgb("f3e9ff"))
    strip.Position=glintStart;strip.Size=UDim2.fromScale(.55,1);strip.Visible=false
    local gradient=Instance.new("UIGradient")
    gradient.Rotation=17
    gradient.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.36,1),NumberSequenceKeypoint.new(.46,.83),
        NumberSequenceKeypoint.new(.52,.34),NumberSequenceKeypoint.new(.59,.87),NumberSequenceKeypoint.new(.72,1),
        NumberSequenceKeypoint.new(1,1),
    })
    gradient.Parent=strip
    local sweep=Tween:Create(strip,TweenInfo.new(.9,Enum.EasingStyle.Linear),{Position=UDim2.fromScale(1.06,0)})
    local pop=Tween:Create(scale,TweenInfo.new(.13,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1.13})
    local settle=Tween:Create(scale,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1})
    sweep.Completed:Connect(function() strip.Visible=false end)
    pop.Completed:Connect(function(state)
        if state==Enum.PlaybackState.Completed then settle:Play() end
    end)
    card.Destroying:Once(function() sweep:Destroy();pop:Destroy();settle:Destroy() end)
    return {strip=strip,sweep=sweep,scale=scale,pop=pop,settle=settle,
        interval=highlight.interval,next=workspace:GetServerTimeNow()+highlight.delay}
end
-- Bundles read as a pile: more crates behind the front one, with the count on a tag.
local function offerArt(card,product,x,y,size)
    local holder=W.box(card,"Art",x,y,size,size)
    if not product.quantity then icon(holder,product.icon or Art[product.section],0,0,size); return holder end
    local behind=product.quantity>=10 and 2 or product.quantity>=5 and 1 or 0
    local front=behind>0 and size*.82 or size
    if behind==2 then
        icon(holder,Shop.sectionById[product.section].icon,-size*.06,size*.02,size*.6,2).ImageTransparency=.15
        icon(holder,Shop.sectionById[product.section].icon,size*.46,size*.02,size*.6,2).ImageTransparency=.15
    elseif behind==1 then
        icon(holder,Shop.sectionById[product.section].icon,size*.36,0,size*.64,2).ImageTransparency=.15
    end
    icon(holder,Shop.sectionById[product.section].icon,(size-front)/2-(behind==1 and size*.1 or 0),size-front,front,3)
    if product.quantity==1 then return holder end
    local tagWidth=math.max(46,size*.42)
    local tag=W.box(holder,"Quantity",size-tagWidth+6,size-30,tagWidth,28,C.purple,5); Style.round(tag,8)
    local label=W.text(tag,"Label",0,0,tagWidth,28,"×"..product.quantity,size<100 and 14 or 17,C.white,Enum.Font.GothamBlack)
    label.TextXAlignment=Enum.TextXAlignment.Center; label.ZIndex=6
    return holder
end

-- On a wide panel the two rows of timed boosts sit beside the permanent unlock.
local function redemptionCard(menu,offer,index,owned,text)
    local key=offer.id==Shop.KeyId
    local width=(menu.inner-36)/4
    local x,y,w,h=((index-1)%3)*(width+12),math.floor((index-1)/3)*192,width,180
    if key then x,y,h=menu.inner-width,0,372 end
    if menu.compact then x,y,w,h=0,(index-1)*110,menu.inner,100 end
    local card=W.box(menu.offers,offer.id,x,y,w,h,key and W.rgb("102634") or C.ink)
    local function line(name,top,value,size,color)
        local label=W.text(card,name,8,top,w-16,26,value,size,color,Enum.Font.GothamBold)
        label.TextXAlignment=Enum.TextXAlignment.Center
    end
    local cost=Shop.commas(offer.shardCost).." Shards"
    local button
    if menu.compact then
        icon(card,offer.icon,6,26,48)
        local title=W.text(card,"Title",58,11,w-176,23,offer.name,16,C.white,Enum.Font.GothamBold)
        title.TextScaled=true
        local cap=Instance.new("UITextSizeConstraint");cap.MaxTextSize=16;cap.Parent=title
        W.text(card,"Kind",58,36,w-174,24,key and "One piece" or offer.detail,14,C.muted,Enum.Font.GothamBold)
        W.text(card,"Owned",58,62,w-174,20,"Owned ×"..owned,13,C.muted,Enum.Font.GothamBold)
        W.text(card,"Cost",w-114,11,110,26,cost,14,C.mint,Enum.Font.GothamBold)
        button=Style.button(card,"Buy",w-116,44,106,42,text,true)
    else
        if key then
            icon(card,offer.icon,(w-122)/2,16,122)
            line("Title",152,offer.name,21,C.white)
            local hint=wrapped(card,"Kind",16,182,w-32,58,"Choose a missing crate item from a set you’ve started.",15,C.muted,Enum.Font.GothamBold)
            hint.TextXAlignment=Enum.TextXAlignment.Center
            line("Owned",244,"Owned ×"..owned,14,C.muted)
        else
            icon(card,offer.icon,12,12,68)
            W.text(card,"Title",90,11,w-94,24,offer.name,17,C.white,Enum.Font.GothamBold)
            W.text(card,"Kind",90,36,w-94,21,offer.detail,16,C.muted,Enum.Font.GothamBold)
            W.text(card,"Owned",90,58,w-94,20,"Owned ×"..owned,13,C.muted,Enum.Font.GothamBold)
        end
        line("Cost",h-90,cost,19,C.mint)
        button=Style.button(card,"Buy",14,h-56,w-28,42,text,true)
    end
    return card,button
end

function Menu:refresh()
    if not self.status then return end
    local data,profile=self:profile()
    local section=Shop.sections[self.section]
    local crates=section.crateId~=nil or section.id=="crate"
    for i,tab in self.tabs do tab.BackgroundColor3=i==self.section and C.purple or C.line end
    self.blurb.Text=section.crateId and section.blurb.."\n"..oddsLine(section) or section.blurb
    if section.id=="crate" then
        local chance=data and data.crateChance or 25
        self.blurb.Text=("Double the crates on a winning roll. Item odds stay the same.\nCurrent win drop chance %.2f%% · Bot %.2f%%"):format(chance,chance*require(shared.Bots).CrateChanceScale)
    end
    self.exchangeButton.Visible=section.id=="christmas" and self.restricted==false
    self.exchangeButton.Text=self.exchange and "Buy instead" or "Exchange"
    if self.exchange then
        self.blurb.Text=("Trade 2 Season 1 crates for each Christmas crate.\nSeason 1 crates owned: %s"):format(Shop.commas(data and data.owned[Season.id] or 0))
    end
    local shards=section.id=="shards"
    local redeem=shards and not self.buyShards
    if redeem then self.blurb.Text="Activate stored boosts in Class setup. Use Collection Keys in Collections to unlock a missing piece." end
    self.contentsButton.Visible=shards or crates and self.links.contents~=nil
    self.contentsButton.Text=shards and (redeem and "Buy Shards" or "Spend Shards") or "Items & odds"
    self.contentsButton.Active=not self.reveal.active and not self.confirmation; self.contentsButton.Selectable=self.contentsButton.Visible and self.contentsButton.Active
    local focusId=Gui.SelectedObject and Gui.SelectedObject:GetAttribute("ProductId")
    for _,card in self.cards do card:Destroy() end
    self.cards={}; self.buttons={}; self.bundleEffects={}
    local products=redeem and Shop.redemptions or section.products
    local inner=self.inner or 992
    local gap=#products>3 and 12 or 16
    local cardWidth=(inner-(#products-1)*gap)/#products
    local focused
    for i,base in products do
        local product=offerForPlayer(base)
        local card,button
        local title=product.name or Shop.title(product)
        local cost=self.exchange and Shop.ChristmasCosts[product.id]
        local highlight=not cost and crateHighlights[product.id]
        local text,active=self:offerState(product,profile)
        if redeem then
            card,button=redemptionCard(self,product,i,data and data.owned[product.id] or 0,text)
        elseif self.compact then
            -- Phone-width rows: art, name and markdown on the left; sale price over the button on the right.
            local narrow=inner<420
            local side=narrow and 124 or 160
            local art=narrow and 60 or 72
            local left=art+(narrow and 20 or 26)
            local textWidth=inner-left-side-20
            card=W.box(self.offers,product.id,0,(i-1)*110,inner,100,C.ink)
            offerArt(card,product,narrow and 10 or 12,(100-art)/2,art)
            if narrow and product.minutes then title=("%d MIN"):format(product.minutes) end
            local name=W.text(card,"Title",left,product.listPrice and 10 or 24,textWidth,26,title,narrow and 17 or 20,C.white,Enum.Font.GothamBlack)
            name.TextScaled=true
            local limit=Instance.new("UITextSizeConstraint"); limit.MinTextSize=11; limit.MaxTextSize=narrow and 17 or 20; limit.Parent=name
            W.text(card,"Kind",left,product.listPrice and 36 or 50,textWidth,20,section.unit,narrow and 13 or 14,C.muted,Enum.Font.GothamBold)
            if not cost then savingsBadge(card,product,left,64,narrow) end
            local priceY,priceHeight=highlight and 27 or 8,highlight and 24 or 30
            if cost then
                local label=W.text(card,"Cost",inner-side-12,8,side,28,cost.." Season 1 crates",15,C.mint,Enum.Font.GothamBold)
                label.TextScaled=true
            elseif narrow then
                priceRow(card,product,left+60,64,textWidth-52,24,Enum.HorizontalAlignment.Left,false,"list")
                priceRow(card,product,inner-side-12,priceY,side,priceHeight,Enum.HorizontalAlignment.Right,false,"sale")
            else
                priceRow(card,product,inner-side-12,priceY,side,priceHeight,Enum.HorizontalAlignment.Right,false)
            end
            button=Style.button(card,"Buy",inner-side-12,highlight and 53 or 44,side,42,text,true)
        else
            card=W.box(self.offers,product.id,(i-1)*(cardWidth+gap),0,cardWidth,372,C.ink)
            local art=shards and math.min(cardWidth-4,80+i*12) or math.min(150,cardWidth-44)
            offerArt(card,product,(cardWidth-art)/2,30+(150-art)/2,art)
            if not cost then savingsBadge(card,product,12,12,highlight~=nil) end
            local name=W.text(card,"Title",8,196,cardWidth-16,32,title,cardWidth<240 and 22 or 26,C.white,Enum.Font.GothamBlack)
            name.TextXAlignment=Enum.TextXAlignment.Center
            local kind=W.text(card,"Kind",8,228,cardWidth-16,20,section.unit,15,C.muted,Enum.Font.GothamBold)
            kind.TextXAlignment=Enum.TextXAlignment.Center
            if cost then
                local label=W.text(card,"Cost",8,258,cardWidth-16,36,cost.." Season 1 crates",22,C.mint,Enum.Font.GothamBold)
                label.TextXAlignment=Enum.TextXAlignment.Center
            else
                priceRow(card,product,8,258,cardWidth-16,36,Enum.HorizontalAlignment.Center,cardWidth>=240)
            end
            button=Style.button(card,"Buy",16,310,cardWidth-32,46,text,true)
        end
        Style.surface(card,10)
        if highlight then table.insert(self.bundleEffects,bundleAnimation(card,highlight,self.compact)) end
        card:SetAttribute("ShopOffer",product.id)
        button:SetAttribute("ProductId",product.id)
        button.TextSize=#text>12 and 14 or 18
        button.Active=active; button.Selectable=active; button.AutoButtonColor=active
        button.BackgroundColor3=active and C.purple or C.line
        button.Activated:Connect(function() self:buy(product) end)
        if active then
            local border=card:FindFirstChildOfClass("UIStroke")
            card.MouseEnter:Connect(function() border.Color=C.purple end)
            card.MouseLeave:Connect(function() border.Color=C.line end)
        end
        self.cards[i]=card; self.buttons[i]=button
        if focusId==product.id then focused=button end
    end
    if focusId then Gui.SelectedObject=focused and focused.Selectable and focused or (gamepad() and self.tabs[self.section] or nil) end
    local restricted=(crates or redeem) and self.restricted and (self.policyFailed and "Could not confirm crate availability for your region. Reopen the shop to retry."
        or "Paid crates and crate boosts are unavailable in your region.")
    self.status.Text=self.message or restricted or self.exchange and "Select a bundle to review the trade." or profile and not profile.ready and profile.status
        or not profile and "Loading inventory…" or redeem and "Each redemption gives one stored token. No Robux will be charged." or "Purchases are saved to your inventory as soon as Roblox confirms them."
    self.status.TextColor3=self.message and C.white or C.muted
    self:tick()
end

function Menu:showChristmas()
    local Preview=require(script.Parent.InventoryPreview)
    if self.opened or self.pending or not self.available or self.restricted~=false then return false end
    local packs=shared.HolidayPacks
    local featured={packs.SaintNicholas,packs.PolarLights,packs.Yeti,packs.Krampus,
        packs.SnowGlobe,packs.Gingerbread,packs.JackFrost,packs.CandyCane}
    self:openCrateOffers("christmas")
    if not self.opened then return false end
    self.overlay.Visible=false
    local root=W.box(self.gui,"ChristmasSeries",0,0,0,0,W.rgb("071429"),40)
    root.Size=UDim2.fromScale(1,1)
    root.BackgroundTransparency=.28
    root.Active=true
    local panel=W.box(root,"Panel",0,0,820,574,C.white)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.5)
    Style.round(panel,22)
    W.stroke(panel,W.rgb("a1eaff"),2)
    local gradient=Instance.new("UIGradient")
    gradient.Color=ColorSequence.new(W.rgb("245597"),W.rgb("101733"))
    gradient.Rotation=90
    gradient.Parent=panel
    local fit=Instance.new("UIScale")
    fit.Parent=panel
    local function resize()
        fit.Scale=math.max(.01,math.min(1.3,(root.AbsoluteSize.X-24)/820,(root.AbsoluteSize.Y-24)/574))
    end
    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    local function center(parent,name,y,width,height,value,size,color)
        local label=W.text(parent,name,6,y,width-12,height,value,size,color,Enum.Font.GothamBlack)
        label.TextXAlignment=Enum.TextXAlignment.Center
        return label
    end
    center(panel,"Event",14,820,23,"❄   LIMITED TIME   ❄",17,W.rgb("b5f5ff"))
    center(panel,"Title",38,820,54,"Christmas Series is here!",41,C.white)
    for i,module in featured do
        local item=Catalog.byId["skin_xmas_"..require(module).key]
        local color=W.rgb(Catalog.rarityColors[item.rarity])
        local card=W.box(panel,item.id,28+(i-1)%4*194,106+math.floor((i-1)/4)*182,182,168,C.ink:Lerp(color,.2))
        Style.round(card,12)
        W.stroke(card,color,2)
        center(card,"Rarity",5,182,21,item.rarity:upper(),14,color)
        local size=module==packs.Krampus and 66 or module==packs.SaintNicholas and 86 or 100
        Preview.icon(card,item,(182-size)/2,80-size/2,size)
        local name=center(card,"Item",131,182,26,item.name,17,C.white)
        name.TextScaled=true
        local limit=Instance.new("UITextSizeConstraint")
        limit.MaxTextSize=17
        limit.Parent=name
    end
    center(panel,"Hint",466,820,26,"Buy Christmas crates or trade in Season 1 crates.",18,W.rgb("c8eaff"))
    local close=Style.button(panel,"Cancel",744,18,54,48,"X",false)
    close.BackgroundColor3=W.rgb("b83248")
    local shop=Style.button(panel,"VisitShop",242,504,336,52,"Shop Christmas Crates",true)
    icon(panel,Shop.sectionById.christmas.icon,154,482,82)
    self.confirmation=root
    self.promo=true
    close.Activated:Connect(function() self:setOpen(false) end)
    shop.Activated:Connect(function()
        self:closeConfirmation()
        self.overlay.Visible=true
        self:resize()
        if gamepad() then Gui.SelectedObject=self.exchangeButton end
    end)
    if gamepad() then Gui.SelectedObject=shop end
    return true
end

function Menu:openCrateOffers(sectionId)
    if not self.available or Gui.MenuIsOpen or self.confirmation or self.reveal.active
        or not self.opened and self.beforeOpen and not self.beforeOpen() then return end
    self:setSection(table.find(Shop.sections,Shop.sectionById[sectionId or "crates"]))
    self:setOpen(true)
end

function Menu:setAvailable(available)
    self.available=available; self.gui.Enabled=available
    if not available then self:setOpen(false) end
end

function Menu:setOpen(open)
    if open and (not self.available or Gui.MenuIsOpen) then return end
    if self.opened==open then return end
    if open and self.beforeOpen and self.beforeOpen()==false then return end
    if self.clear then self.clear() end
    self.opened=open; self.overlay.Visible=open
    self.gui:SetAttribute("MenuOpen",open)
    if not self.controls then
        local module=player.PlayerScripts:FindFirstChild("PlayerModule")
        if module then local ok,value=pcall(function() return require(module):GetControls() end); if ok then self.controls=value end end
    end
    local core=game:GetService("StarterGui")
    if open then
        self.playerListWasEnabled=core:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
        core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        if self.controls then self.controls:Disable() end
        CAS:BindActionAtPriority("NOVA_ShopMovement",function() return Enum.ContextActionResult.Sink end,false,
            Enum.ContextActionPriority.High.Value+35,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
            Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,
            Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D)
        Run:BindToRenderStep("NOVA_ShopMovement",Enum.RenderPriority.Last.Value+1,function()
            local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then humanoid:Move(Vector3.zero,false); humanoid.Jump=false end
        end)
        Gui.SelectedObject=gamepad() and self.tabs[self.section] or nil
        if self.popTween then self.popTween:Cancel() end
        self.pop.Scale=.94
        self.popTween=Tween:Create(self.pop,TweenInfo.new(.18,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1})
        self.popTween:Play()
        self:fetchPrices(Shop.sections[self.section])
        if self.policyFailed then self:checkPolicy() end
        if not self.preloaded then
            self.preloaded=true
            task.spawn(function() pcall(function() Content:PreloadAsync({Art.xp,Art.crate,Art.xpFlip,Art.crateFlip,Season.icon,Shop.sectionById.mystic.icon}) end) end)
        end
    else
        self.exchange=false
        self:closeConfirmation();self.reveal:hide()
        if self.playerListWasEnabled~=nil then core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,self.playerListWasEnabled) end
        CAS:UnbindAction("NOVA_ShopMovement"); Run:UnbindFromRenderStep("NOVA_ShopMovement")
        if self.controls then self.controls:Enable() end
        Gui.SelectedObject=gamepad() and self.available and self.launcher or nil
    end
    self:refresh()
    if open then self:showDelivery() end
end
return Menu
