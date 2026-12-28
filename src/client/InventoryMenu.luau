local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Gui=game:GetService("GuiService")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local Catalog=require(shared.InventoryCatalog)
local Model=require(shared.Inventory)
local W=require(script.Parent.Widgets)
local Preview=require(script.Parent.InventoryPreview)
local Batch=require(script.Parent.BatchOneVisuals)
local Style=require(script.Parent.InventoryStyle)
local MobilePanel=require(script.Parent.MobilePanel)
local mobile=UIS.TouchEnabled
local C=W.colors
local Menu={}; Menu.__index=Menu
local detailButtonHeight=40
local detailPreviewY=312
local detailActionY=detailPreviewY+detailButtonHeight+8
local itemDetailsHeight=detailActionY+detailButtonHeight+14
local function gamepad() return UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" end
local function wrapped(parent,name,x,y,w,h,text,size,color)
    local label=W.text(parent,name,x,y,w,h,text,size,color)
    label.TextWrapped=true; label.TextTruncate=Enum.TextTruncate.None
    return label
end
function Menu.new(playerGui,clear,beforeOpen)
    local self=setmetatable({clear=clear,beforeOpen=beforeOpen,category=1,rarity=0,ownership=1,sort=1,onlyFavorites=false,
        available=true,cards={},query="",opened=false},Menu)
    self.remote=shared:WaitForChild("InventoryRequest")
    local gui=Instance.new("ScreenGui"); gui.Name="NOVAInventory"; gui.ResetOnSpawn=false; gui.DisplayOrder=8
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.Parent=playerGui; self.gui=gui
    local launcher=W.button(gui,"InventoryButton",16,96,220,72,"",false); self.launcher=launcher
    launcher.BackgroundColor3=C.panel; W.stroke(launcher,C.line)
    local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,10); corner.Parent=launcher
    Preview.icon(launcher,"crates",8,8,56)
    W.text(launcher,"Label",76,0,136,72,"Inventory",26,C.white,Enum.Font.GothamBlack)
    local launcherScale=Instance.new("UIScale"); launcherScale.Parent=launcher
    local overlay=Instance.new("ScrollingFrame"); overlay.Name="InventoryOverlay"; overlay.ZIndex=20
    overlay.Size=UDim2.fromScale(1,1); overlay.BackgroundColor3=C.ink; overlay.BackgroundTransparency=.12
    overlay.BorderSizePixel=0; overlay.ScrollBarThickness=4; overlay.ScrollBarImageColor3=C.purple
    overlay.CanvasSize=UDim2.fromOffset(0,0); overlay.ScrollingDirection=Enum.ScrollingDirection.Y
    overlay.Active=true; overlay.Visible=false; overlay.Parent=gui; self.overlay=overlay
    local origin=W.box(overlay,"Origin",0,0,0,0); origin.Position=UDim2.fromScale(.5,.5)
    local fit=Instance.new("UIScale"); fit.Parent=origin
    local panel=W.box(origin,"Panel",-520,-325,1040,650,C.panel); self.panel=panel; panel.Active=true
    self.pop=Instance.new("UIScale"); self.pop.Parent=panel
    Style.surface(panel,12)
    if mobile then MobilePanel.disableScroll(overlay) end
    self.origin=origin; self.fit=fit; self.launcherScale=launcherScale
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:resize() end)
    Preview.icon(panel,"crates",18,10,62)
    W.text(panel,"Title",94,21,510,39,"Your inventory",29,C.white,Enum.Font.GothamBlack)
    self.currency=W.text(panel,"Shards",660,26,270,32,"0 Shards",18,C.mint,Enum.Font.GothamBold)
    self.currency.TextXAlignment=Enum.TextXAlignment.Right
    self.close=Style.button(panel,"Close",954,24,62,40,"×",false); self.close.TextSize=26
    self.tabs={}
    local mobileNames={bullets="Bullets",backgrounds="Cards",sounds="Sounds"}
    for i,category in Catalog.categories do
        local tab=Style.button(panel,"Tab_"..category.id,24+(i-1)*166,92,162,44,"",false)
        Preview.icon(tab,category.id,4,6,32)
        W.text(tab,"Label",42,0,116,44,mobile and (mobileNames[category.id] or category.name) or category.name,18,C.white,Enum.Font.GothamBold)
        tab.Activated:Connect(function() self:setCategory(i) end); self.tabs[i]=tab
    end
    local setupTab=Style.button(panel,"Tab_ClassSetup",0,92,138,44,"",false)
    Preview.icon(setupTab,"skins",4,6,32)
    W.text(setupTab,"Label",42,0,90,44,mobile and "Class" or "Class setup",16,C.white,Enum.Font.GothamBold)
    setupTab.Activated:Connect(function() self:setCategory(#Catalog.categories+1) end)
    table.insert(self.tabs,setupTab)
    if mobile then
        local boosts=Style.button(panel,"Tab_Boosts",0,92,138,44,"",false)
        Preview.icon(boosts,Catalog.byId[Catalog.tokens[1]],4,6,32)
        W.text(boosts,"Label",42,0,90,44,"Boosts",16,C.white,Enum.Font.GothamBold)
        boosts.Activated:Connect(function() self:setCategory(#Catalog.categories+2) end)
        table.insert(self.tabs,boosts)
    end
    for _,tab in self.tabs do
        tab.Label.TextScaled=true
        local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=11;limit.MaxTextSize=18;limit.Parent=tab.Label
    end
    local search=Instance.new("TextBox"); search.Name="Search"; search.Position=UDim2.fromOffset(24,152)
    search.Size=UDim2.fromOffset(350,38); search.BackgroundColor3=C.ink; search.TextColor3=C.white
    search.PlaceholderText="Search your items…"; search.PlaceholderColor3=C.muted; search.Text=""
    search.ClearTextOnFocus=false; search.TextSize=18; search.Font=Enum.Font.GothamBold; search.ZIndex=5; search.Parent=panel
    Style.surface(search,8)
    self.search=search
    search:GetPropertyChangedSignal("Text"):Connect(function()
        self.query=search.Text:lower()
        self:refreshFilters()
    end)
    self.rarityButton=Style.button(panel,"RarityFilter",386,152,174,44,"All rarities",false)
    self.sortButton=Style.button(panel,"Sort",572,152,222,44,"Sort: Equipped",false)
    self.favoriteFilter=Style.button(panel,"FavoritesFilter",806,152,210,44,"Favorites: All",false)
    self.ownershipFilter=Style.button(panel,"OwnershipFilter",826,152,190,44,"Unlocked",false)
    self.ownershipFilter.Activated:Connect(function()
        self.ownership=(self.ownership+1)%3; self.scroll.CanvasPosition=Vector2.zero; self:refreshFilters()
    end)
    self.rarityButton.Activated:Connect(function() self.rarity=(self.rarity+1)%(#Catalog.rarities+1); self:refreshFilters() end)
    self.sortButton.Activated:Connect(function() self.sort=self.sort%3+1; self:refreshFilters() end)
    self.favoriteFilter.Activated:Connect(function() self.onlyFavorites=not self.onlyFavorites; self:refreshFilters() end)
    local scroll=Instance.new("ScrollingFrame"); scroll.Name="Items"; scroll.Position=UDim2.fromOffset(24,210)
    scroll.Size=UDim2.fromOffset(628,382); scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0
    scroll.ScrollBarThickness=4; scroll.ScrollBarImageColor3=C.purple; scroll.ScrollingDirection=Enum.ScrollingDirection.Y
    scroll.CanvasSize=UDim2.fromOffset(0,0); scroll.Active=true; scroll.Parent=panel; self.scroll=scroll
    if mobile then
        MobilePanel.disableScroll(scroll)
        self.pager=MobilePanel.pager(panel,function() self.selected=nil; self:refresh() end)
        self.pager.root.Position=UDim2.fromOffset(188,530)
    end
    self.empty=wrapped(panel,"Empty",48,300,570,92,"Loading inventory…",18,C.muted); self.empty.TextXAlignment=Enum.TextXAlignment.Center
    self.count=W.text(panel,"Count",24,594,628,22,"",14,C.muted,Enum.Font.GothamBold)
    local details=W.box(panel,"Details",676,210,340,itemDetailsHeight,C.ink); self.details=details
    Style.surface(details,10)
    self.preview=W.box(details,"Preview",14,4,312,142)
    self.itemName=W.text(details,"ItemName",18,154,304,30,"Select an item",24,C.white,Enum.Font.GothamBold)
    self.itemRarity=W.text(details,"Rarity",18,188,304,42,"",16,C.muted,Enum.Font.GothamBold)
    self.itemRarity.TextYAlignment=Enum.TextYAlignment.Top
    self.itemRarity.TextTruncate=Enum.TextTruncate.None
    self.description=wrapped(details,"Description",18,233,304,74,"",18,C.muted)
    self.description.Font=Enum.Font.GothamBold
    self.previewButton=Style.button(details,"PreviewSound",18,detailPreviewY,304,detailButtonHeight,"Preview item",false)
    self.previewButton.Activated:Connect(function()
        local item=Catalog.byId[self.selected]
        if item and not self.reveal.active then self:openPreview(item) end
    end)
    self.focus=require(script.Parent.InventoryFocus).new(gui,function()
        Gui.SelectedObject=gamepad() and (self.contents.root and (self.contents.selectedCard or self.contents.closeButton) or self.previewButton) or nil
    end)
    self.contents=require(script.Parent.CrateContents).new(gui,function()
        Gui.SelectedObject=gamepad() and self.contentsButton or nil
    end,function(item)
        self:openPreview(item)
    end,function(crate,count) self:request("open",crate.id,count) end)
    self.contentsButton=Style.button(details,"ViewContents",178,detailPreviewY,144,detailButtonHeight,"Items & odds",false)
    player:GetAttributeChangedSignal("PaidRandomAllowed"):Connect(function() self:refresh() end)
    self.contentsButton.Visible=false
    self.playSoundButton=Style.button(details,"PlaySound",178,detailPreviewY,144,detailButtonHeight,"Play sound",false)
    self.playSoundButton.Visible=false
    self.playSoundButton.Activated:Connect(function()
        local item=Catalog.byId[self.selected]
        if item and item.category=="sounds" and self.playSoundButton.Active then
            Preview.stopSounds(self.gui); Preview.sound(self.gui,item)
        end
    end)
    self.contentsButton.Activated:Connect(function()
        local item=Catalog.byId[self.selected]
        if item and item.rewards and not self.reveal.active then
            self.contents:show(item,self.data,self.profile and self.profile.ready and not self.busy)
        end
    end)
    self.action=Style.actionButton(details,"EquipOrOpen",18,detailActionY,196,detailButtonHeight,"Equip")
    self.batchButtons={}
    for _,count in {3,5} do
        local button=Style.actionButton(details,"Open"..count,18,detailActionY,80,detailButtonHeight,"Open "..count)
        button.Visible=false;button.TextSize=14;self.batchButtons[count]=button
        button.Activated:Connect(function() if button.Active and self.selected then self:request("open",self.selected,count) end end)
    end
    self.favorite=Style.button(details,"Favorite",226,detailActionY,96,detailButtonHeight,"Favorite",false); self.favorite.TextSize=16
    self.action.Activated:Connect(function()
        local item=Catalog.byId[self.selected]
        if item and self.action.Active then self:request(item.category=="crates" and "open" or "equip",item.id) end
    end)
    self.favorite.Activated:Connect(function() if self.favorite.Active and self.selected then self:request("favorite",self.selected) end end)
    self.status=W.text(panel,"Status",24,622,992,20,"Loading inventory…",14,C.muted,Enum.Font.GothamBold)
    self.useToken=function(id,complete)
        if self.busy or not self.profile or not self.profile.ready then complete(false,"Inventory is busy. Please try again.");return end
        self.busy=true;self:refresh()
        task.spawn(function()
            local ok,response=pcall(function() return self.remote:InvokeServer("useToken",id) end)
            self.busy=false
            if ok and response.profile then self:accept(response.profile) end
            self:refresh();complete(ok and response.ok,ok and response.message or "Connection interrupted. Please try again.")
        end)
    end
    self.setup=require(script.Parent.ClassSetup).new(panel,self.useToken)
    for _,attribute in {"Level","Prestige","PrestigeMaster","ReducedEffects"} do
        player:GetAttributeChangedSignal(attribute):Connect(function() if self.classPage and self.opened then self:refresh() end end)
    end
    self.reveal=require(script.Parent.CrateReveal).new(panel,function()
        self:refresh(); Gui.SelectedObject=gamepad() and self.action or nil
    end,{
        remaining=function(id) return self.data and self.data.owned[id] or 0 end,
        open=function(id,count)
            if self.busy then return end
            self.reveal:hide();self.selected=id;self:request("open",id,count)
        end,
        isEquipped=function(item) return self.data and self.data.equipped[item.category]==item.id end,
        equip=function(item)
            -- Model.equip toggles existing equipment, so never resend an equipped reward.
            if self.data and self.data.equipped[item.category]==item.id then return true end
            if self.busy or not self.profile or not self.profile.ready then return false,"Inventory is busy. Please try again." end
            self.busy=true
            local ok,response=pcall(function() return self.remote:InvokeServer(item.tokenKind and "useToken" or "equip",item.id) end)
            self.busy=false
            if ok and response.profile then self:accept(response.profile) end
            self:refresh()
            if item.tokenKind and ok and response.ok then return true end
            if self.data and self.data.equipped[item.category]==item.id then return true end
            return false,ok and response.message or "Connection interrupted. Please try again."
        end,
    })
    self.retirementNotice=require(script.Parent.InventoryRetirementNotice).new(gui,function(sequence,complete)
        task.spawn(function()
            local ok,response=pcall(function() return self.remote:InvokeServer("ackRetirements",tostring(sequence)) end)
            if ok and response.profile then self:accept(response.profile) end
            complete(ok and response.ok,ok and response.message or "Could not connect. Please try again.")
            if ok and response.ok and gamepad() then Gui.SelectedObject=self.close end
        end)
    end)
    self.reveal.onReady=function()
        if self.compact then
            local height=self.reveal.overlay:GetAttribute("ContentHeight") or 650
            self.overlay.CanvasPosition=Vector2.new(0,math.max(0,height*self.fit.Scale-self.overlay.AbsoluteSize.Y+24))
        end
    end
    launcher.Activated:Connect(function() self:setOpen(not self.opened) end)
    self.close.Activated:Connect(function() self:setOpen(false) end)
    Gui.MenuOpened:Connect(function() self:setOpen(false) end)
    Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function()
        if not self.opened or not Gui.SelectedObject then return end
        local boundary=self.retirementNotice.root.Visible and self.retirementNotice.root or self.focus.root or self.contents.root or (self.reveal.active and self.reveal.overlay or self.overlay)
        if boundary and not Gui.SelectedObject:IsDescendantOf(boundary) then
            if self.retirementNotice.root.Visible then Gui.SelectedObject=self.retirementNotice.button; return end
            if self.focus.root then Gui.SelectedObject=self.focus.root.Panel.ClosePreview; return end
            if self.contents.root then Gui.SelectedObject=self.contents.closeButton; return end
            local done=self.reveal.active and boundary:FindFirstChild("Continue")
            if self.reveal.active then Gui.SelectedObject=done and done.Visible and done or nil
            else Gui.SelectedObject=self.close end
        end
    end)
    shared:WaitForChild("InventoryState").OnClientEvent:Connect(function(profile) self:accept(profile) end)
    CAS:BindActionAtPriority("NOVA_InventoryClose",function(_,state)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then
            if self.focus.root then
                self.focus:hide();Gui.SelectedObject=gamepad() and (self.contents.root and (self.contents.selectedCard or self.contents.closeButton) or self.previewButton) or nil
            elseif self.contents.root then self.contents:close()
            elseif self.reveal.active then self.reveal:hide(); self:refresh(); Gui.SelectedObject=gamepad() and self.action or nil
            else self:setOpen(false) end
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.Escape,Enum.KeyCode.ButtonB)
    CAS:BindActionAtPriority("NOVA_InventoryTabs",function(_,state,input)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin and not self.reveal.active and not self.focus.root and not self.contents.root then
            self:setCategory(((self.classPage or self.category)-1+(input.KeyCode==Enum.KeyCode.ButtonR1 and 1 or -1))%#self.tabs+1)
            Gui.SelectedObject=self.tabs[self.classPage or self.category]
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1)
    self:resize(); self:refresh()
    task.spawn(function()
        local ok,response=pcall(function() return self.remote:InvokeServer("read") end)
        if ok and response.profile then self:accept(response.profile) else self.message="Could not load inventory. Reopen to retry."; self:refresh() end
    end)
    return self
end
function Menu:accept(profile)
    if not profile or self.profile and profile.version<self.profile.version then return end
    for _,id in profile.data and profile.data.equipped or {} do
        Batch.preload(Catalog.byId[id])
    end
    self.profile=profile; self.data=profile.data; self:refresh()
    self:showRetirementNotice()
end
function Menu:showRetirementNotice()
    local notice=self.profile and self.profile.ready and self.data and self.data.retirementNotice
    if notice and self.available and self.retirementShownSequence~=notice.sequence then
        self:setOpen(true)
        if self.opened then self.retirementShownSequence=notice.sequence end
    end
    self.retirementNotice:update(notice,self.opened and self.available)
end
function Menu:resize()
    if not self.status then return end
    local width,height=self.overlay.AbsoluteSize.X,self.overlay.AbsoluteSize.Y
    if width<1 or height<1 then return end
    if self.lastWidth and math.abs(width-self.lastWidth)>1 and self.reveal.active then self.reveal:hide() end
    self.lastWidth=width
    self.launcherScale.Scale=math.min(1,math.max(.5,(self.gui.AbsoluteSize.X-32)/220))
    local compact=not mobile and (width<1000 or height<560)
    local panelWidth=compact and math.min(720,math.max(340,width-24)) or 1040
    local function rect(object,x,y,w,h) object.Position=UDim2.fromOffset(x,y); object.Size=UDim2.fromOffset(w,h) end
    self.compact=compact; self.columns=compact and (panelWidth<580 and 2 or 3) or 3
    self.cardWidth=compact and math.floor((panelWidth-48-(self.columns-1)*10)/self.columns) or 196
    self.panel.Title.TextSize=compact and 24 or 29
    rect(self.panel.Title,compact and 78 or 94,compact and 18 or 21,compact and panelWidth-154 or 510,39)
    rect(self.currency,compact and 78 or 660,compact and 54 or 26,compact and panelWidth-156 or 270,compact and 22 or 32)
    self.currency.TextSize=compact and 14 or 18; self.currency.TextXAlignment=compact and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
    rect(self.close,panelWidth-86,24,62,40)
    local tabColumns=compact and (panelWidth<580 and 3 or 4) or #self.tabs
    local tabWidth=(panelWidth-48-(tabColumns-1)*4)/tabColumns
    for i,tab in self.tabs do
        rect(tab,24+((i-1)%tabColumns)*(tabWidth+4),92+math.floor((i-1)/tabColumns)*48,tabWidth,44)
        local textOnly=mobile or compact
        tab.Sprite.Visible=not textOnly
        rect(tab.Label,textOnly and 3 or 42,0,textOnly and tabWidth-6 or tabWidth-46,44)
        tab.Label.TextSize=compact and (panelWidth<580 and 14 or 16) or 15
        tab.Label.TextXAlignment=textOnly and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
        if mobile then tab.Label.TextTruncate=Enum.TextTruncate.None end
    end
    local filterY=92+math.ceil(#self.tabs/tabColumns)*48+12
    if compact then
        rect(self.search,24,filterY,panelWidth-48,44)
        local fw=(panelWidth-64)/3
        rect(self.rarityButton,24,filterY+54,fw,44); rect(self.sortButton,32+fw,filterY+54,fw,44)
        rect(self.favoriteFilter,40+fw*2,filterY+54,fw,44)
        self.rarityButton.TextSize=14; self.sortButton.TextSize=14; self.favoriteFilter.TextSize=14
        rect(self.ownershipFilter,24,filterY+108,panelWidth-48,40)
        self.gridY=filterY+160; self.detailsY=self.gridY+344
        rect(self.scroll,24,self.gridY,panelWidth-48,312)
        rect(self.empty,40,self.gridY+72,panelWidth-80,92)
        rect(self.count,24,self.gridY+316,panelWidth-48,22)
        rect(self.details,24,self.detailsY,panelWidth-48,itemDetailsHeight)
        rect(self.status,24,self.detailsY+itemDetailsHeight+10,panelWidth-48,24)
    else
        rect(self.search,24,152,254,44); rect(self.rarityButton,290,152,150,44)
        rect(self.sortButton,452,152,160,44); rect(self.favoriteFilter,624,152,190,44)
        rect(self.ownershipFilter,826,152,190,44)
        self.sortButton.TextSize=15; self.favoriteFilter.TextSize=15
        self.rarityButton.TextSize=18; self.sortButton.TextSize=18; self.favoriteFilter.TextSize=18
        rect(self.scroll,24,210,628,mobile and 312 or 382); rect(self.empty,48,300,570,92)
        rect(self.count,24,mobile and 582 or 594,628,22)
        rect(self.details,676,210,340,itemDetailsHeight); rect(self.status,24,210+itemDetailsHeight+6,992,20)
    end
    local dw=self.details.Size.X.Offset
    rect(self.preview,14,4,dw-28,142); rect(self.itemName,18,154,dw-36,30)
    rect(self.itemRarity,18,188,dw-36,42); rect(self.description,18,233,dw-36,74)
    local panelHeight=compact and self.detailsY+460 or 650
    self.setupTop=compact and filterY or 152
    if self.classPage and not mobile then
        panelHeight=math.max(650,self.setupTop+require(script.Parent.ClassSetup).height(panelWidth-48)+24)
    end
    self.panel.Size=UDim2.fromOffset(panelWidth,panelHeight)
    self.fit.Scale=mobile and MobilePanel.fit(self.overlay.AbsoluteSize,panelWidth,panelHeight)
        or compact and math.min(1,(width-24)/panelWidth) or math.max(.01,math.min(1.3,(width-48)/1040,(height-48)/panelHeight))
    self.overlay.ScrollingEnabled=compact
    self.overlay.CanvasSize=compact and UDim2.fromOffset(0,panelHeight*self.fit.Scale+24) or UDim2.fromOffset(0,0)
    self.origin.Position=compact and UDim2.new(.5,0,0,12) or UDim2.fromScale(.5,.5)
    self.panel.Position=UDim2.fromOffset(-panelWidth/2,compact and 0 or -panelHeight/2)
    self:refresh()
end
function Menu:setCategory(index)
    if self.reveal.active or self.contents.root then return end
    self.classPage=index>#Catalog.categories and index or nil
    if not self.classPage then self.category=index end
    if self.pager then self.pager.page=1 end
    self.selected=nil; self.scroll.CanvasPosition=Vector2.zero
    if self.compact then self.overlay.CanvasPosition=Vector2.zero end
    self.message=nil; self:resize()
end
function Menu:refreshFilters()
    if self.pager then self.pager.page=1; self.selected=nil end
    self:refresh()
end
function Menu:refresh()
    if not self.status then return end
    local data=self.data
    self.focus:updateSet(data,self.profile and self.profile.ready,self.busy,self.setEquipMessage)
    local classPage=self.classPage~=nil
    for _,object in {self.search,self.rarityButton,self.sortButton,self.favoriteFilter,self.ownershipFilter,self.scroll,self.empty,self.count,self.details,self.status} do object.Visible=not classPage end
    for i,tab in self.tabs do tab.BackgroundColor3=i==(self.classPage or self.category) and C.purple or C.line end
    local setupView=mobile and (self.classPage==#Catalog.categories+2 and "boosts" or "gear") or nil
    self.setup:update(data,self.panel.Size.X.Offset-48,self.setupTop or 152,classPage and self.opened==true,
        self.profile and self.profile.ready and not self.busy,setupView)
    if classPage then
        if self.pager then self.pager.root.Visible=false end
        return
    end
    local category=Catalog.categories[self.category].id
    self.currency.Text=("%d Shards"):format(data and data.shards or 0)
    self.rarityButton.Text=self.rarity==0 and "All rarities" or Catalog.rarities[self.rarity]
    self.sortButton.Text="Sort: "..({"Equipped","Rarity","Name"})[self.sort]
    self.favoriteFilter.Text=self.onlyFavorites and "Favorites: Only" or "Favorites: All"
    if self.compact then
        self.sortButton.Text=({"Equipped","Rarity","Name"})[self.sort]
        self.favoriteFilter.Text=self.onlyFavorites and "Favorites" or "All items"
    end
    self.ownershipFilter.Text=({"All items","Unlocked","Locked"})[self.ownership+1]
    self.rarityButton.BackgroundColor3=self.rarity~=0 and C.purple or C.line
    self.sortButton.BackgroundColor3=self.sort~=1 and C.purple or C.line
    self.ownershipFilter.BackgroundColor3=self.ownership~=1 and C.purple or C.line
    self.favoriteFilter.BackgroundColor3=self.onlyFavorites and C.purple or C.line
    local focusId=Gui.SelectedObject and Gui.SelectedObject:GetAttribute("ItemId")
    for _,card in self.cards do card:Destroy() end; self.cards={}
    local items={}
    if data then for _,item in Catalog.items do
        if item.category==category and (Batch.hasOverlay(item) and not item.limited or item.category=="crates" and not item.unreleased or (self.pendingOpen and self.pendingOpen.id==item.id) or Model.owns(data,item.id))
            and (self.ownership==0 or Model.owns(data,item.id)==(self.ownership==1))
            and (self.rarity==0 or item.rarity==Catalog.rarities[self.rarity])
            and (not self.onlyFavorites or data.favorites[item.id])
            and (self.query=="" or (item.name.." "..(item.setName or "")):lower():find(self.query,1,true)) then table.insert(items,item) end
    end end
    table.sort(items,function(a,b)
        if self.sort==1 then
            local ae,be=data.equipped[category]==a.id,data.equipped[category]==b.id
            if ae~=be then return ae end
        elseif self.sort==2 then
            local ar,br=Catalog.rarityIndex(a.rarity),Catalog.rarityIndex(b.rarity)
            if ar~=br then return ar>br end
        end
        return a.name<b.name
    end)
    local cw,columns=self.cardWidth or 196,self.columns or 3
    local first,last=1,#items
    local selectedIndex=table.find(items,Catalog.byId[self.selected])
    if self.pager then
        if selectedIndex then self.pager.page=math.ceil(selectedIndex/(columns*2)) end
        first,last=self.pager:range(#items,columns*2)
    end
    if not selectedIndex then self.selected=items[first] and items[first].id or nil end
    local focused
    for index=first,last do
        local item=items[index]
        local i=index-first+1
        local card=Style.button(self.scroll,item.id,2+((i-1)%columns)*(cw+10),2+math.floor((i-1)/columns)*156,cw,144,"",false,true)
        card:SetAttribute("ItemId",item.id); card:SetAttribute("InventoryCard",true); card.BackgroundColor3=C.ink
        local border=card:FindFirstChildOfClass("UIStroke")
        border.Color=self.selected==item.id and C.mint or C.line
        local owned=Model.owns(data,item.id)
        local icon=Preview.icon(card,item,7,1,84)
        if not owned then
            local assets=require(shared.BatchOneAssets)
            local key=item.artIndex and (item.category.."-"..(math.floor(item.artIndex/16)+1).."-locked") or "chest-locked"
            if not item.image and item.visual~="prism_veil" and item.visual~="dragonforge" and item.visual~="riftglass" and item.visual~="cipher" and item.visual~="supernova" and item.visual~="starfade" and item.visual~="armory" and item.visual~="event_horizon" and item.category~="skins" and assets[key] then icon.Image=assets[key] end
            icon.ImageTransparency=.25
            if icon:GetAttribute("SolidSkin") then icon.BackgroundTransparency=.25 end
        end
        local accent=W.box(card,"Rarity",10,137,cw-20,3,(owned or item.prestigePack) and W.rgb(Catalog.rarityColors[item.rarity]) or C.muted); Style.round(accent,2)
        W.text(card,"Name",10,87,cw-20,25,item.name,self.compact and 17 or 18,owned and C.white or C.muted,Enum.Font.GothamBold)
        local badge=category=="crates" and ("×%d"):format(data.owned[item.id] or 0)
            or data.equipped[category]==item.id and "EQUIPPED" or item.default and "DEFAULT" or Model.owns(data,item.id) and "OWNED" or "LOCKED"
        W.text(card,"State",92,17,cw-98,22,badge,cw<170 and 11 or 12,owned and C.mint or C.muted,Enum.Font.GothamBold)
        if data.favorites[item.id] then W.text(card,"Favorite",cw-39,47,30,24,"★",22,W.rgb("ffc857")) end
        W.text(card,"RarityLabel",10,114,cw-20,20,item.rarity,14,(owned or item.prestigePack) and W.rgb(Catalog.rarityColors[item.rarity]) or C.muted,Enum.Font.GothamBold)
        card.Activated:Connect(function()
            self.selected=item.id; self:refresh()
            if self.compact then self.overlay.CanvasPosition=Vector2.new(0,(self.detailsY-12)*self.fit.Scale) end
        end)
        self.cards[i]=card; if focusId==item.id then focused=card end
    end
    if focusId then Gui.SelectedObject=focused or (gamepad() and self.tabs[self.category] or nil) end
    if not mobile then self.scroll.CanvasSize=UDim2.fromOffset(0,4+math.ceil(#items/columns)*156) end
    self.empty.Visible=#items==0
    self.empty.Text=not data and (self.profile and self.profile.status or "Loading inventory…")
        or (self.query~="" or self.rarity~=0 or self.onlyFavorites or self.ownership~=0) and "No items match these filters."
        or category=="crates" and "No crates yet. Owned crates will appear here." or "No items in this category yet."
    self.count.Text=("%d ITEM%s"):format(#items,#items==1 and "" or "S")
    for _,button in self.batchButtons do button.Visible=false end
    local item=Catalog.byId[self.selected]
    self.details.Visible=item~=nil
    if item then
        Preview.draw(self.preview,item,data.equipped)
        self.itemName.TextScaled=true
        if not self.itemName:FindFirstChildOfClass("UITextSizeConstraint") then
            local limits=Instance.new("UITextSizeConstraint"); limits.MaxTextSize=24; limits.MinTextSize=14; limits.Parent=self.itemName
        end
        self.itemName.Text=item.name; self.itemRarity.Text=item.rarity..(item.setName and "\n"..item.setName or item.default and "\nDefault" or "")
        self.itemRarity.TextColor3=W.rgb(Catalog.rarityColors[item.rarity]); self.description.Text=item.description
        self.description.TextSize=item.category=="crates" and 14 or 17
        if item.rewards then
            local odds=Catalog.crateOdds(item)
            local lines={("Drop chances per opening · %d items"):format(odds.items)}
            for index=1,#odds.rarities,2 do
                local row=odds.rarities[index]
                local text=("%s %.2f%%"):format(row.rarity,row.percent)
                local nextRow=odds.rarities[index+1]
                if nextRow then text..=(" · %s %.2f%%"):format(nextRow.rarity,nextRow.percent) end
                table.insert(lines,text)
            end
            table.insert(lines,odds.equalItems and ("Each item %.3f%% · duplicates pay Shards"):format(odds.perItemPercent)
                or item.rarityWeighted and "Equal within rarity · duplicates pay Shards"
                or "Weighted item chances · duplicates pay Shards")
            self.description.Text=table.concat(lines,"\n")
        end
        local crate=item.rewards~=nil
        local soundItem=item.category=="sounds"
        local split=crate or soundItem
        local width=self.details.Size.X.Offset-36
        self.previewButton.Size=UDim2.fromOffset(split and (width-8)/2 or width,detailButtonHeight)
        self.previewButton.TextSize=split and 14 or 18
        local audible=soundItem and (item.setId~=nil or (item.sound~=nil and item.sound~=""))
        self.playSoundButton.Visible=soundItem
        self.playSoundButton.Position=UDim2.fromOffset(18+(width+8)/2,detailPreviewY)
        self.playSoundButton.Size=UDim2.fromOffset((width-8)/2,detailButtonHeight)
        self.playSoundButton.TextSize=14
        self.playSoundButton.Text=audible and "Play sound" or "Silent"
        self.playSoundButton.Active=audible and not self.reveal.active
        self.playSoundButton.Selectable=soundItem and self.playSoundButton.Active
        self.playSoundButton.AutoButtonColor=self.playSoundButton.Active
        self.contentsButton.Position=UDim2.fromOffset(18+(width+8)/2,detailPreviewY)
        self.contentsButton.Size=UDim2.fromOffset((width-8)/2,detailButtonHeight)
        self.contentsButton.Visible=crate
        self.contentsButton.Active=not self.reveal.active;self.contentsButton.Selectable=self.contentsButton.Active
        self.previewButton.Text=item.collectionId and "Preview set" or "Preview item"
        self.previewButton.Visible=true; self.previewButton.Active=not self.reveal.active
        local retry=self.pendingOpen and self.pendingOpen.id==item.id
        self.action.Text=self.busy and "Working…" or retry and "Retry opening" or not Model.owns(data,item.id) and (category=="crates" and "Earn in a duel" or "Locked") or category=="crates" and "Open crate"
            or data.equipped[category]==item.id and (item.default and "Default equipped" or "Unequip") or "Equip"
        local active=(retry or Model.owns(data,item.id)) and self.profile.ready and not self.busy and not self.reveal.active and not (item.default and data.equipped[category]==item.id)
        self.action.Active=active; self.action.Selectable=active; self.action.AutoButtonColor=active
        self.action.BackgroundColor3=active and C.purple or C.line
        self.favorite.Text=data.favorites[item.id] and "★ Saved" or "☆ Favorite"
        self.favorite.Selectable=Model.owns(data,item.id) and not self.reveal.active
        self.favorite.Active=Model.owns(data,item.id) and self.profile.ready and not self.busy and not self.reveal.active
        self.action.TextSize=18;self.favorite.TextSize=16
        if crate then
            local available=Model.availableCrates(data,item.id,player:GetAttribute("PaidRandomAllowed"))
            if available==0 and not retry then
                active=false
                self.action.Active=false;self.action.Selectable=false;self.action.AutoButtonColor=false
                self.action.BackgroundColor3=C.line
            end
            local choices={self.action}
            for _,count in {3,5} do
                local button=self.batchButtons[count]
                button.Visible=available>=count and not self.pendingOpen
                if button.Visible then table.insert(choices,button) end
                button.Active=active;button.Selectable=button.Visible and active;button.AutoButtonColor=active
                button.BackgroundColor3=active and C.purple or C.line
            end
            local size=(width-44-#choices*6)/#choices
            for i,button in choices do
                W.placeAction(button,18+(i-1)*(size+6),detailActionY,size,detailButtonHeight)
                button.TextSize=14
            end
            self.favorite.Position=UDim2.fromOffset(18+width-44,detailActionY);self.favorite.Size=UDim2.fromOffset(44,detailButtonHeight)
            self.favorite.Text=data.favorites[item.id] and "★" or "☆"
            if retry then self.action.Text="Retry "..(self.pendingOpen.count or 1)
            elseif available>0 then self.action.Text="Open 1"
            elseif (data.owned[item.id] or 0)>0 then self.action.Text="Paid crates unavailable" end
        else
            W.placeAction(self.action,18,detailActionY,width-108,detailButtonHeight)
            self.favorite.Position=UDim2.fromOffset(18+width-96,detailActionY);self.favorite.Size=UDim2.fromOffset(96,detailButtonHeight)
        end
    end
    self.status.Text=self.message or self.profile and self.profile.status or "Loading inventory…"
    self.contents:update(data,self.profile and self.profile.ready and not self.busy and not self.reveal.active)
end
function Menu:openPreview(item)
    if not self.data then return end
    self.setEquipMessage=nil
    if item.collectionId then
        self.focus:showSet(item,self.data,self.profile and self.profile.ready,function(id)
            self:request("equipSet",id)
        end)
    else
        self.focus:show(item,self.data.equipped,Model.owns(self.data,item.id))
    end
end
function Menu:request(action,id,count)
    if self.busy or self.reveal.active or not self.data or not self.profile.ready then return end
    if action=="open" and self.pendingOpen and self.pendingOpen.id~=id then self.message="Retry the previous crate opening first."; self:refresh(); return end
    self.busy=true; self.message=nil
    if action=="equipSet" then self.setEquipMessage=nil end
    local key
    if action=="open" then
        self.pendingOpen=self.pendingOpen or {id=id,key="open:"..(self.data.openSequence+1),count=count or 1}
        key=self.pendingOpen.key
    end
    self:refresh()
    task.spawn(function()
        local serverAction=action=="open" and self.pendingOpen.count>1 and ("open"..self.pendingOpen.count) or action
        local ok,response=pcall(function() return self.remote:InvokeServer(serverAction,id,key) end)
        self.busy=false
        if not ok then self.message=action=="open" and "Connection interrupted. Retry opening to check your reward." or "Connection interrupted. Please try again."
        else
            if response.profile then self:accept(response.profile) end
            if action=="open" and (response.ok or response.message==Model.PaidBlocked or response.message==Model.WalletBlocked or response.message=="You do not own this crate."
                or response.message=="Not enough crates." or response.message=="Invalid crate count." or response.message=="Opening expired." or response.message=="Invalid item." or response.message=="Invalid request." or response.message=="Request already used.") then
                self.pendingOpen=nil
            end
            self.message=response.ok and nil or response.message
            if response.ok and response.receipts then
                self.message="Received "..#response.receipts.." rewards"
                if self.opened and self.available then self.contents:hide();self.focus:hide();self.overlay.CanvasPosition=Vector2.zero;self.reveal:showMany(response.receipts) end
            elseif response.ok and response.receipt then
                local item=Catalog.byId[response.receipt.itemId]
                self.message=response.receipt.duplicate and ("%s duplicate → +%d Shards"):format(item.name,response.receipt.shards) or "Received "..item.name
                if self.opened and self.available then self.contents:hide();self.focus:hide();self.overlay.CanvasPosition=Vector2.zero; self.reveal:show(response.receipt) end
            end
        end
        if action=="equipSet" and self.focus.setView and self.focus.setView.item.id==id then
            self.setEquipMessage=self.message
        end
        self:refresh()
    end)
end
-- Opens the menu on the selected crate (from the shop or a victory roll).
function Menu:showCrates(id)
    id=id or Catalog.rewardCrateId
    self.contents:hide()
    self:setOpen(true)
    if not self.opened then return false end
    local owned=self.data and (self.data.owned[id] or 0)>0
    self.search.Text=""; self.rarity=0; self.ownership=owned and 1 or 0; self.onlyFavorites=false
    self:setCategory(#Catalog.categories)
    self.selected=id; self:refresh()
    return true
end
function Menu:showCrateContents(id)
    id=id or Catalog.rewardCrateId
    if not self:showCrates(id) or not self.data or self.reveal.active then return end
    self.contents:show(Catalog.byId[id],self.data,self.profile and self.profile.ready and not self.busy)
end
function Menu:openVictoryChest()
    if self:showCrates() then self:request("open","crate_season1") end
end
function Menu:setAvailable(available)
    self.available=available; self.gui.Enabled=available
    if not available then self:setOpen(false) end
    self:showRetirementNotice()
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
    if open then
        self.playerListWasEnabled=game:GetService("StarterGui"):GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
        game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        if self.controls then self.controls:Disable() end
        CAS:BindActionAtPriority("NOVA_InventoryMovement",function() return Enum.ContextActionResult.Sink end,false,
            Enum.ContextActionPriority.High.Value+35,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
            Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,
            Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D)
        Run:BindToRenderStep("NOVA_InventoryMovement",Enum.RenderPriority.Last.Value+1,function()
            local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then humanoid:Move(Vector3.zero,false); humanoid.Jump=false end
        end)
        Gui.SelectedObject=gamepad() and self.tabs[self.classPage or self.category] or nil
        if self.popTween then self.popTween:Cancel() end
        self.pop.Scale=.94
        self.popTween=Tween:Create(self.pop,TweenInfo.new(.18,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1})
        self.popTween:Play()
        if not self.data then task.spawn(function()
            local ok,response=pcall(function() return self.remote:InvokeServer("read") end)
            if ok and response.profile then self:accept(response.profile) end
        end) end
    else
        self.contents:hide();self.focus:hide(); self.reveal:hide(); self.search:ReleaseFocus(); Preview.stopSounds(self.gui)
        if self.playerListWasEnabled~=nil then game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,self.playerListWasEnabled) end
        CAS:UnbindAction("NOVA_InventoryMovement"); Run:UnbindFromRenderStep("NOVA_InventoryMovement")
        if self.controls then self.controls:Enable() end
        Gui.SelectedObject=gamepad() and self.available and self.launcher or nil
    end
    self:refresh()
    self.retirementNotice:update(self.profile and self.profile.ready and self.data and self.data.retirementNotice,open and self.available)
end
return Menu
