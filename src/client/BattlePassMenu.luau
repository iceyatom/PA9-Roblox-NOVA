local Players=game:GetService("Players")
local Gui=game:GetService("GuiService")
local Core=game:GetService("StarterGui")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local Pass=require(shared.BattlePass)
local Catalog=require(shared.InventoryCatalog)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local Contents=require(script.Parent.CrateContents)
local C=W.colors
local gold=W.rgb("ffdc86")
local icons={token_xp_15=Catalog.byId.token_xp_15.image,
    crate_season1=require(shared.SeasonOne).icon,crate_mystic=require(shared.Mystic).icon}
local Menu={};Menu.__index=Menu
local pages=Pass.Tiers/Pass.PageSize

local function gamepad() return UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" end
local function label(parent,name,x,y,w,h,value,size,color,align)
    local text=W.text(parent,name,x,y,w,h,value,size,color,Enum.Font.GothamBold)
    text.TextXAlignment=align or Enum.TextXAlignment.Center
    text.TextScaled=true
    local limit=Instance.new("UITextSizeConstraint")
    limit.MaxTextSize=size;limit.Parent=text
    return text
end
local function gradient(parent,a,b)
    local g=Instance.new("UIGradient")
    g.Color=ColorSequence.new(W.rgb(a),W.rgb(b));g.Parent=parent
end
local function enabled(button,active)
    button.Active=active;button.Selectable=active;button.AutoButtonColor=active
    button.TextTransparency=active and 0 or .3
end
local function title(reward)
    if reward.id=="xp" then return "+"..reward.quantity.." XP" end
    if reward.id=="token_xp_15" then return "15 min  ·  2× XP" end
    local name=reward.id=="crate_mystic" and "Mystic" or "Season 1"
    return ("%d %s Crate%s"):format(reward.quantity,name,reward.quantity==1 and "" or "s")
end

function Menu:track(premium,y)
    local track=premium and "Premium" or "Free"
    local row=W.box(self.panel,track,24,y,992,162,premium and Color3.new(1,1,1) or W.rgb("292d35"))
    Style.round(row,13)
    if premium then
        gradient(row,"7734ec","ce457e")
        W.stroke(row,W.rgb("e99bff"),1.5)
    end
    local heading=label(row,"Title",4,54,145,30,string.upper(track),22,premium and gold or C.white)
    heading.Font=Enum.Font.GothamBlack
    local subtitle=label(row,"Access",5,86,143,23,premium and "LOCKED" or "EVERYONE",15,premium and C.white or C.muted)
    if premium then self.access=subtitle end
    local cards={}
    for col=1,Pass.PageSize do
        local x=151+(col-1)*167
        local card=W.box(row,"Slot"..col,x,8,158,146,C.panel)
        Style.round(card,9)
        local image=Instance.new("ImageLabel")
        image.Name="RewardIcon";image.BackgroundTransparency=1;image.ScaleType=Enum.ScaleType.Fit
        image.Position=UDim2.fromOffset(39,4);image.Size=UDim2.fromOffset(80,80);image.Parent=card
        local medal=W.box(card,"XP",51,16,56,56,Color3.new(1,1,1))
        medal.Rotation=45;Style.round(medal,12);gradient(medal,"f2f5fc","8b96ac");W.stroke(medal,C.muted,2)
        local xp=label(medal,"XP",0,0,56,56,"XP",25,C.ink)
        xp.Font=Enum.Font.GothamBlack;xp.Rotation=-45
        local name=label(card,"Reward",6,85,146,25,"",18,C.white)
        local state=label(card,"State",5,114,148,23,"",14,C.muted)
        cards[col]={root=card,image=image,medal=medal,name=name,state=state}
        if premium then
            self.tiers[col]=label(self.panel,"Tier"..col,24+x,131,158,30,"",18,C.muted)
        end
    end
    return cards
end

function Menu.new(parent,clear,settings,inventory)
    local self=setmetatable({clear=clear,inventory=inventory,opened=false,page=1,tiers={},available=true},Menu)
    local gui=Instance.new("ScreenGui")
    gui.Name="NOVABattlePass";gui.ResetOnSpawn=false;gui.DisplayOrder=9
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=parent;self.gui=gui
    local launcher=W.button(gui,"BattlePassButton",0,0,220,72,"Battle Pass",false)
    launcher.Font=Enum.Font.GothamBlack;launcher.TextSize=26;launcher.BackgroundColor3=C.panel
    launcher.TextColor3=C.white;Style.surface(launcher,10)
    self.launcher=launcher;launcher.Visible=true
    local badge=label(launcher,"RewardReady",0,0,28,28,"!",18,C.ink)
    badge.Position=UDim2.new(1,-13,0,-5);badge.BackgroundTransparency=0;badge.BackgroundColor3=C.mint
    W.round(badge);badge.Visible=false;self.badge=badge
    local function place()
        if UIS.TouchEnabled or launcher.Parent~=gui then return end
        local size=gui.AbsoluteSize
        if size.Y<584 and settings.Position.X.Offset==-16 then
            launcher.AnchorPoint=Vector2.new(.5,0)
            launcher.Position=UDim2.new(.5,0,0,16)
            launcher.Size=UDim2.fromOffset(math.clamp(size.X-488,68,220),72)
        else
            launcher.AnchorPoint=settings.AnchorPoint
            launcher.Position=settings.Position+UDim2.fromOffset(0,160)
            launcher.Size=settings.Size
        end
        local w=launcher.Size.X.Offset
        launcher.Text=w<132 and "Pass" or "Battle Pass"
        launcher.TextSize=math.clamp(math.floor(w/7),16,26)
    end
    settings:GetPropertyChangedSignal("Position"):Connect(place)
    settings:GetPropertyChangedSignal("Size"):Connect(place)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
    place()
    local overlay=W.box(gui,"Overlay",0,0,0,0,C.ink,20)
    overlay.Size=UDim2.fromScale(1,1);overlay.BackgroundTransparency=.08
    overlay.Active=true;overlay.Visible=false;self.overlay=overlay
    local panel=W.box(overlay,"Panel",0,0,1040,646,C.panel)
    Style.surface(panel,16);self.panel=panel
    panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale");scale.Parent=panel
    local heading=label(panel,"Title",26,14,274,55,"Battle Pass",43,C.white,Enum.TextXAlignment.Left)
    heading.Font=Enum.Font.GothamBlack
    local season=label(panel,"Season",305,25,130,34,string.upper(Pass.Name),19,gold)
    season.BackgroundTransparency=0;season.BackgroundColor3=W.rgb("483063");Style.round(season,8)
    self.back=Style.button(panel,"Previous",661,18,58,48,"‹",false)
    self.pageLabel=label(panel,"Page",720,18,140,48,"",20,C.white)
    self.forward=Style.button(panel,"Next",861,18,58,48,"›",false)
    self.close=Style.button(panel,"Close",956,18,60,48,"×",false)
    self.back.TextSize=34;self.forward.TextSize=34;self.close.TextSize=30
    self.rank=label(panel,"Rank",26,74,250,30,"",23,C.white,Enum.TextXAlignment.Left)
    self.progress=label(panel,"Progress",300,74,714,30,"",20,C.muted,Enum.TextXAlignment.Right)
    local bar=W.box(panel,"Bar",24,112,992,10,C.line);W.round(bar)
    self.fill=W.box(bar,"Fill",0,0,0,10,Color3.new(1,1,1))
    W.round(self.fill);gradient(self.fill,"8754ff","ffac7b")
    self.premium=self:track(true,166)
    self.free=self:track(false,340)
    self.message=label(panel,"Message",24,504,992,22,"",16,C.muted)
    self.disclosure=label(panel,"Disclosure",24,526,992,20,
        "Premium crates contain random items. Check both odds lists before buying. Duplicates award Shards.",16,C.white)
    self.buy=Style.button(panel,"Upgrade",24,554,358,66,"",true)
    self.buy.TextSize=22;self.buy.Font=Enum.Font.GothamBlack
    self.buy.TextScaled=true
    local buySize=Instance.new("UITextSizeConstraint");buySize.MaxTextSize=22;buySize.Parent=self.buy
    self.claim=Style.button(panel,"Claim",650,554,366,66,"",true)
    self.claim.TextSize=23;self.claim.Font=Enum.Font.GothamBlack
    self.contents=Contents.new(gui,function()
        if gamepad() then Gui.SelectedObject=self.tokens.root.Visible and self.tokens.back or self.close end
    end)
    local function showOdds(id)
        self.contents:show(Catalog.byId[id],inventory.data,false)
        self.contents.hint.Text="Drop chances per crate"
        self.contents.openButton.Visible=false
        for _,button in self.contents.batchButtons do button.Visible=false end
    end
    self.tokens=require(script.Parent.PassTokenMenu).new(gui,function() self:closeTokens() end,
        showOdds,function(profile) self:accept(profile) end)
    for index,id in {"crate_season1","crate_mystic"} do
        local odds=Style.button(panel,"Odds"..index,396,548+(index-1)*41,240,34,index==1 and "Season 1 crate odds" or "Mystic crate odds",false)
        odds.TextSize=16
        odds.Activated:Connect(function()
            showOdds(id)
        end)
    end
    local function resize()
        local size=overlay.AbsoluteSize
        self:layout(size.X<size.Y and size.X<850)
        scale.Scale=math.clamp(math.min((size.X-18)/panel.Size.X.Offset,(size.Y-18)/panel.Size.Y.Offset),.01,1.15)
    end
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize);resize()
    self.back.Activated:Connect(function() self:move(-1) end)
    self.forward.Activated:Connect(function() self:move(1) end)
    self.close.Activated:Connect(function() self:setOpen(false) end)
    launcher.Activated:Connect(function() self:setOpen(true) end)
    self.claim.Activated:Connect(function() self:collect() end)
    self.buy.Activated:Connect(function()
        if not self.buy.Active then return end
        self.tokens:show(true)
        if gamepad() then Gui.SelectedObject=self.tokens.back end
    end)
    Gui.MenuOpened:Connect(function() self:setOpen(false) end)
    Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function()
        local selected=Gui.SelectedObject
        if not self.opened or not selected then return end
        if self.contents.root then
            if not selected:IsDescendantOf(self.contents.root) then Gui.SelectedObject=self.contents.closeButton end
        elseif self.tokens.root.Visible then
            if not selected:IsDescendantOf(self.tokens.root) then Gui.SelectedObject=self.tokens.back end
        elseif not selected:IsDescendantOf(panel) then Gui.SelectedObject=self.close end
    end)
    CAS:BindActionAtPriority("NOVA_BattlePass",function(_,state,input)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then
            local key=input.KeyCode
            if key==Enum.KeyCode.ButtonB or key==Enum.KeyCode.Escape then
                if self.contents.root then self.contents:close() elseif self.tokens.root.Visible then self:closeTokens() else self:setOpen(false) end
            elseif not self.contents.root and not self.tokens.root.Visible then self:move(key==Enum.KeyCode.ButtonL1 and -1 or 1) end
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1,Enum.KeyCode.ButtonB,Enum.KeyCode.Escape)
    for _,key in {"BattlePassXP","PaidRandomAllowed","ProgressionReady"} do
        player:GetAttributeChangedSignal(key):Connect(function() self:refresh() end)
    end
    shared:WaitForChild("InventoryState").OnClientEvent:Connect(function(profile)
        self:accept(profile)
    end)
    self:refresh()
    return self
end

-- Keep all five columns in portrait by moving the track titles above the cards.
-- Remember the original bounds so rotating back restores the desktop layout.
function Menu:layout(narrow)
    if narrow==(self.original~=nil) then return end
    local panel=self.panel
    if not narrow then
        for object,bounds in self.original do
            object.Position=bounds.position;object.Size=bounds.size
        end
        self.original=nil
    else
        self.original={}
    end
    self.message.TextWrapped=narrow
    self.disclosure.TextWrapped=narrow
    for _,cards in {self.premium,self.free} do
        for _,card in cards do card.name.TextWrapped=narrow end
    end
    if not narrow then return end
    local function place(object,x,y,w,h)
        self.original[object]={position=object.Position,size=object.Size}
        if x then object.Position=UDim2.fromOffset(x,y) end
        object.Size=UDim2.fromOffset(w,h)
    end
    place(panel,nil,nil,660,958)
    place(self.close,564,12,72,60)
    place(self.rank,24,84,190,36)
    place(self.progress,220,84,416,36)
    place(panel.Bar,24,130,612,10)
    place(self.back,24,156,90,58)
    place(self.pageLabel,114,156,432,58)
    place(self.forward,546,156,90,58)
    for i,tier in self.tiers do place(tier,32+(i-1)*121,228,112,32) end
    for index,cards in {self.premium,self.free} do
        local row=cards[1].root.Parent
        place(row,24,264+(index-1)*224,612,212)
        place(row.Title,14,3,165,34)
        place(row.Access,433,3,165,34)
        for i,card in cards do
            place(card.root,8+(i-1)*121,38,112,166)
            place(card.image,16,4,80,80)
            place(card.medal,28,16,56,56)
            place(card.name,4,82,104,51)
            place(card.state,3,134,106,26)
        end
    end
    place(self.message,24,702,612,37)
    place(self.disclosure,24,740,612,38)
    place(panel.Odds1,24,782,300,56)
    place(panel.Odds2,336,782,300,56)
    place(self.buy,24,856,330,72)
    place(self.claim,366,856,270,72)
end

function Menu:closeTokens()
    self.tokens:show(false)
    if not Pass.Active then self:setOpen(false)
    elseif gamepad() then Gui.SelectedObject=self.buy end
end

function Menu:accept(profile)
    if profile and (not self.latest or profile.version>=self.latest.version) then self.latest=profile end
    self:refresh()
end
function Menu:refresh()
    local profile=self.inventory.profile
    if self.latest and (not profile or self.latest.version>=profile.version) then profile=self.latest end
    local ready=profile and profile.ready and player:GetAttribute("ProgressionReady")
    local data=profile and profile.data
    local state=data and data.passes[Pass.Id] or Pass.validate(nil)
    local xp=player:GetAttribute("BattlePassXP") or 0
    local tier=Pass.tier(xp)
    local allowed=player:GetAttribute("PaidRandomAllowed")
    local owned=state.unlocked and allowed==true
    local amount=data and data.passTokens or 0
    self.tokens:update(amount,state.unlocked,profile and profile.ready,allowed)
    local count=Pass.available(state,tier,owned)
    self.badge.Visible=Pass.Active and ready==true and count>0
    if not self.opened then return end
    if self.jump and ready then
        local first=math.min(tier,state.free,owned and state.premium or tier)
        self.page=math.min(pages,math.floor(first/Pass.PageSize)+1)
        self.jump=false
    end
    self.rank.Text=("Tier %d / %d"):format(tier,Pass.Tiers)
    self.progress.Text=tier==Pass.Tiers and Pass.Name.." complete" or
        ("%d / %d XP to tier %d"):format(xp%Pass.XPPerTier,Pass.XPPerTier,tier+1)
    self.fill.Size=UDim2.fromScale(tier==Pass.Tiers and 1 or xp%Pass.XPPerTier/Pass.XPPerTier,1)
    self.pageLabel.Text=("Page %d / %d"):format(self.page,pages)
    enabled(self.back,self.page>1);enabled(self.forward,self.page<pages)
    self.access.Text=owned and "UNLOCKED" or "LOCKED"
    for col=1,Pass.PageSize do
        local n=(self.page-1)*Pass.PageSize+col
        self.tiers[col].Text="TIER "..n
        self.tiers[col].TextColor3=n<=tier and C.mint or n==tier+1 and gold or C.muted
        for _,track in {"free","premium"} do
            local premium=track=="premium"
            local locked=premium and not owned
            local claimed=n<=state[track]
            local available=not locked and n<=tier and not claimed
            local reward=Pass.reward(n,premium)
            local card=self[track][col]
            card.root.BackgroundColor3=locked and W.rgb("343443") or premium and
                (n%5==0 and W.rgb("68366a") or W.rgb("452779")) or W.rgb("1c1f25")
            card.medal.Visible=reward.id=="xp"
            card.image.Visible=not card.medal.Visible
            card.image.Image=icons[reward.id] or ""
            card.image.ImageColor3=locked and (reward.id=="crate_mystic" and W.rgb("879bbb") or W.rgb("a79e94"))
                or premium and Color3.new(1,1,1) or reward.id=="token_xp_15" and W.rgb("bce18f") or W.rgb("cbcbcb")
            card.image.ImageTransparency=locked and .38 or claimed and .4 or 0
            card.name.Text=title(reward)
            card.name.TextColor3=locked and W.rgb("b0b0b8") or premium and gold or C.white
            card.state.Text=claimed and "CLAIMED" or locked and "PASS LOCKED" or available and "READY" or "UPCOMING"
            card.state.TextColor3=available and C.mint or C.muted
        end
    end
    self.message.Text=self.notice or not ready and "Loading progress…" or
        allowed==false and "Premium is unavailable in your region. Free rewards are still available." or
        owned and (Pass.Name.." premium active  •  Claim rewards this season. Extra tokens carry over.") or
        ("Spend one unlock token for "..Pass.Name.." premium, including tiers already reached. Unused tokens carry over.")
    self.message.TextColor3=self.notice and C.white or C.muted
    self.buy.Text=allowed==false and "Premium unavailable" or allowed==nil and "Checking availability…" or
        owned and ("Pass tokens · "..amount.." owned") or amount>0 and ("Unlock premium · "..amount..(amount==1 and " token" or " tokens")) or
        ("Get token · "..Pass.Price.." Robux")
    enabled(self.buy,ready==true and allowed==true)
    self.buy.BackgroundColor3=owned and W.rgb("663991") or self.buy.Active and C.purple or C.line
    self.claim.Text=self.pending and "Saving…" or count>0 and ("Claim all (%d)"):format(count) or "No rewards ready"
    enabled(self.claim,ready==true and count>0 and not self.pending)
    self.claim.BackgroundColor3=self.claim.Active and W.rgb("178660") or C.line
end

function Menu:move(step)
    self.jump=false;self.notice=nil
    self.page=math.clamp(self.page+step,1,pages);self:refresh()
    if gamepad() then Gui.SelectedObject=(step==1 and self.forward.Active or not self.back.Active) and self.forward or self.back end
end
function Menu:collect()
    if self.pending or not self.claim.Active then return end
    self.pending=true;self.notice=nil;self:refresh()
    local ok,result=pcall(function() return shared.InventoryRequest:InvokeServer("claimPass",Pass.Id) end)
    self.pending=false
    if ok and result and result.ok then
        local parts={}
        for _,id in {"xp","token_xp_15","crate_season1","crate_mystic"} do
            local amount=result.passReward.items[id]
            if amount then
                table.insert(parts,id=="token_xp_15" and (amount.." × 15 min 2× XP") or title({id=id,quantity=amount}))
            end
        end
        self.notice="Claimed  •  "..table.concat(parts,"  •  ")
    else
        self.notice=ok and result and result.message or "Could not confirm rewards. Reopen to check your progress."
    end
    self:accept(ok and result and result.profile)
    if self.opened and gamepad() then Gui.SelectedObject=self.close end
end

function Menu:setAvailable(available)
    self.available=available;self.gui.Enabled=self.available
    if not self.available then self:setOpen(false) end
end
function Menu:setOpen(open)
    if self.opened==open then return end
    if open and (not self.available or Gui.MenuIsOpen or self.beforeOpen and not self.beforeOpen()) then return end
    self.clear()
    self.opened=open;self.overlay.Visible=open;self.gui:SetAttribute("MenuOpen",open)
    if open then
        self.jump=true;self.notice=nil
        self.list=Core:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
        Core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        local module=player.PlayerScripts:FindFirstChild("PlayerModule")
        if module then
            local ok,controls=pcall(function() return require(module):GetControls() end)
            if ok and controls then self.controls=controls;controls:Disable() end
        end
        self.panel.Visible=Pass.Active
        if not Pass.Active then self.tokens:show(true) end
        self:refresh()
    else
        self.contents:hide();self.tokens:show(false)
        if self.controls then self.controls:Enable() end
        Core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,self.list)
    end
    Gui.SelectedObject=gamepad() and (open and (Pass.Active and self.close or self.tokens.back) or self.available and self.launcher) or nil
end
return Menu
