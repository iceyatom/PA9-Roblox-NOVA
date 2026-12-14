local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Text=game:GetService("TextService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local Daily=require(shared.DailyRewards)
local Shop=require(shared.ShopCatalog)
local Catalog=require(shared.InventoryCatalog)
local Preview=require(script.Parent.InventoryPreview)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local MobilePanel=require(script.Parent.MobilePanel)
local mobile=UIS.TouchEnabled
local Reveal=require(script.Parent.ShopReveal)
local C=W.colors
local Menu={};Menu.__index=Menu
local function gamepad() return UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" end
local function wrapped(parent,name,x,y,w,h,text,size,color)
    local label=W.text(parent,name,x,y,w,h,text,size,color,Enum.Font.GothamBold)
    label.TextWrapped=true;label.TextTruncate=Enum.TextTruncate.None
    return label
end
function Menu.new(playerGui,clear,beforeOpen,profile)
    local self=setmetatable({available=true,opened=false,clear=clear,beforeOpen=beforeOpen,getProfile=profile,cards={}},Menu)
    self.remote=shared:WaitForChild("InventoryRequest")
    local gui=Instance.new("ScreenGui");gui.Name="NOVADailyRewards";gui.ResetOnSpawn=false;gui.DisplayOrder=9
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=playerGui;self.gui=gui
    self.launcher=W.button(gui,"DailyButton",16,256,220,72,"Daily check-in",false)
    self.launcher.BackgroundColor3=C.panel;self.launcher.Font=Enum.Font.GothamBlack;self.launcher.TextSize=26
    Style.surface(self.launcher,10)
    local badge=W.text(self.launcher,"RewardReady",0,0,28,28,"!",18,C.ink,Enum.Font.GothamBlack)
    badge.AnchorPoint=Vector2.new(.5,.5);badge.Position=UDim2.new(1,-2,0,9)
    badge.BackgroundTransparency=0;badge.BackgroundColor3=C.mint
    badge.TextXAlignment=Enum.TextXAlignment.Center;badge.ZIndex=6;badge.Visible=false
    W.round(badge);W.stroke(badge,C.ink,2);self.badge=badge
    self.launcherScale=Instance.new("UIScale");self.launcherScale.Parent=self.launcher
    local overlay=Instance.new("ScrollingFrame");overlay.Name="DailyOverlay";overlay.ZIndex=20
    overlay.Size=UDim2.fromScale(1,1);overlay.BackgroundColor3=C.ink;overlay.BackgroundTransparency=.08
    overlay.BorderSizePixel=0;overlay.ScrollBarThickness=4;overlay.ScrollBarImageColor3=C.purple
    overlay.CanvasSize=UDim2.fromOffset(0,0);overlay.ScrollingDirection=Enum.ScrollingDirection.Y
    overlay.Active=true;overlay.Visible=false;overlay.Parent=gui;self.overlay=overlay
    self.panel=W.box(overlay,"Panel",0,0,1040,620,C.panel);self.panel.Active=true;Style.surface(self.panel,12)
    self.title=W.text(self.panel,"Title",24,22,850,62,"Daily check-in",46,C.white,Enum.Font.GothamBlack)
    self.title.TextScaled=true;self.title.TextTruncate=Enum.TextTruncate.None
    local titleLimit=Instance.new("UITextSizeConstraint");titleLimit.MaxTextSize=46;titleLimit.Parent=self.title
    self.close=Style.button(self.panel,"Close",950,28,56,46,"×",false);self.close.TextSize=30
    self.progress=wrapped(self.panel,"LoginProgress",24,91,990,40,"",30,C.mint)
    self.progress.Font=Enum.Font.GothamBold
    self.forecast=W.text(self.panel,"Forecast",24,144,990,46,Daily.SeasonName.." rewards",26,C.white,Enum.Font.GothamBold)
    self.back=Style.button(self.panel,"PreviousRewards",0,0,44,44,"‹",false)
    self.forward=Style.button(self.panel,"NextRewards",0,0,44,44,"›",false)
    self.back.TextSize=32;self.forward.TextSize=32
    self.back.SelectionOrder=1;self.forward.SelectionOrder=2
    self.back.NextSelectionRight=self.forward;self.forward.NextSelectionLeft=self.back
    self.close.NextSelectionDown=self.forward
    self.back.NextSelectionUp=self.close;self.forward.NextSelectionUp=self.close
    self.back.Activated:Connect(function() self:moveTrack(-1) end)
    self.forward.Activated:Connect(function() self:moveTrack(1) end)
    local grid=Instance.new("ScrollingFrame")
    grid.Name="Rewards";grid.BackgroundTransparency=1;grid.BorderSizePixel=0
    grid.ScrollingDirection=Enum.ScrollingDirection.X;grid.ScrollBarThickness=6;grid.ScrollBarImageColor3=C.purple
    grid.Active=true;grid.Parent=self.panel;self.grid=grid
    self:buildTrack()
    self.rules=wrapped(self.panel,"Rules",24,480,990,48,"Each UTC login day unlocks a reward. Missed days do not reset your progress.",20,C.white)
    self.claim=Style.actionButton(self.panel,"Claim",24,537,420,64,"Claim reward")
    self.status=wrapped(self.panel,"Status",24,610,990,46,"",20,C.muted)
    -- Keep the celebration outside the scrolling forecast, including on phones.
    self.revealLayer=W.box(gui,"DailyCelebration",0,0,0,0,C.ink,40)
    self.revealLayer.Size=UDim2.fromScale(1,1);self.revealLayer.BackgroundTransparency=.08
    self.revealLayer.Active=true;self.revealLayer.Visible=false
    self.revealPanel=W.box(self.revealLayer,"Panel",0,0,900,650,C.ink)
    self.revealPanel.AnchorPoint=Vector2.new(.5,.5);self.revealPanel.Position=UDim2.fromScale(.5,.5)
    self.revealPanel.ClipsDescendants=true;Style.surface(self.revealPanel,12)
    if mobile then MobilePanel.attach(self.revealLayer,self.revealPanel) end
    self.reveal=Reveal.new(self.revealPanel,function() self:hideReveal() end)
    self.launcher.Activated:Connect(function() self:setOpen(not self.opened) end)
    self.close.Activated:Connect(function() self:setOpen(false) end)
    self.claim.Activated:Connect(function() self:checkIn() end)
    Gui.MenuOpened:Connect(function() self:setOpen(false) end)
    Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function()
        if not self.opened or not Gui.SelectedObject then return end
        if self.reveal.active then
            if not Gui.SelectedObject:IsDescendantOf(self.revealPanel) then
                local done=self.reveal.overlay and self.reveal.overlay:FindFirstChild("Continue")
                Gui.SelectedObject=done and done.Visible and done or nil
            end
        elseif not Gui.SelectedObject:IsDescendantOf(self.overlay) then Gui.SelectedObject=self.close end
    end)
    CAS:BindActionAtPriority("NOVA_DailyClose",function(_,state)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then
            if self.reveal.active then self:hideReveal() else self:setOpen(false) end
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.Escape,Enum.KeyCode.ButtonB)
    CAS:BindActionAtPriority("NOVA_DailyTrack",function(_,state,input)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin and not self.reveal.active then
            self:moveTrack(input.KeyCode==Enum.KeyCode.ButtonR1 and 1 or -1)
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1)
    shared:WaitForChild("InventoryState").OnClientEvent:Connect(function(value) self:accept(value) end)
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if self.reveal.active then self:hideReveal() else self:refresh() end
    end)
    local elapsed=0
    local connection=Run.Heartbeat:Connect(function(dt)
        elapsed+=dt;if elapsed<1 then return end;elapsed=0
        self:refresh()
        self:tryPrompt()
    end)
    gui.Destroying:Once(function() connection:Disconnect();self.reveal:hide() end)
    self:refresh()
    return self
end
function Menu:profile()
    local value=self.getProfile and self.getProfile()
    if value and (not self.latest or value.version>self.latest.version) then return value end
    return self.latest or value
end
function Menu:accept(profile)
    if profile and (not self.latest or profile.version>=self.latest.version) then self.latest=profile end
    self:refresh()
end
function Menu:tryPrompt()
    if self.opened or not self.available or self.pending or Gui.MenuIsOpen then return end
    local now=workspace:GetServerTimeNow()
    local prompted=self.promptedOn==math.floor(now/Daily.DaySeconds)
    local profile=self:profile()
    if not profile or not profile.ready or not profile.data then return end
    if not prompted and Daily.status(profile.data).claimable then
        if not self.canAutoOpen or self.canAutoOpen() then self:setOpen(true) end
    elseif self.afterDaily and not self.reveal.active and self.afterDaily() then
        self.afterDaily=nil
    end
end
local cardWidth,cardGap=188,12
local cardStride=cardWidth+cardGap
local cardHeight=252
local lastCard=Daily.Days+1

function Menu:buildTrack()
    self.grid.CanvasSize=UDim2.fromOffset(lastCard*cardStride-cardGap+4,0)
    for day=1,lastCard do
        local reward=Daily.reward(day)
        local root=W.box(self.grid,"Day"..day,2+(day-1)*cardStride,2,cardWidth,cardHeight,C.ink)
        Style.surface(root,10)
        local label=W.text(root,"Day",10,12,cardWidth-20,35,day==lastCard and "DAY 31+" or "DAY "..day,25,C.white,Enum.Font.GothamBold)
        label.TextXAlignment=Enum.TextXAlignment.Center
        local iconSize=70
        local previewId=reward.kind=="pack" and Daily.PackItems[1] or reward.id
        Preview.icon(root,previewId and Catalog.byId[previewId] or "skins",(cardWidth-iconSize)/2,52,iconSize)
        local title=wrapped(root,"Reward",10,132,cardWidth-20,68,Daily.title(reward),23,C.white)
        title.Font=Enum.Font.GothamBold;title.TextXAlignment=Enum.TextXAlignment.Center
        local status=wrapped(root,"State",8,cardHeight-42,cardWidth-16,30,"",16,C.muted)
        status.Font=Enum.Font.GothamBold;status.TextXAlignment=Enum.TextXAlignment.Center
        self.cards[day]={root=root,status=status}
    end
end

function Menu:moveTrack(direction)
    local grid=self.grid
    local step=math.max(1,grid.AbsoluteWindowSize.X-grid.AbsoluteSize.X/grid.Size.X.Offset*cardStride)
    local edge=math.max(0,grid.AbsoluteCanvasSize.X-grid.AbsoluteWindowSize.X)
    grid.CanvasPosition=Vector2.new(math.clamp(grid.CanvasPosition.X+direction*step,0,edge),0)
end

function Menu:showCurrent(day)
    task.defer(function()
        if not self.opened then return end
        local grid=self.grid
        local scale=grid.AbsoluteSize.X/math.max(1,grid.Size.X.Offset)
        local edge=math.max(0,grid.AbsoluteCanvasSize.X-grid.AbsoluteWindowSize.X)
        grid.CanvasPosition=Vector2.new(math.clamp((math.min(day,lastCard)-1)*cardStride*scale,0,edge),0)
    end)
end

function Menu:refresh()
    local profile=self:profile()
    local data=profile and profile.data
    local state=data and Daily.status(data)
    local ready=profile and profile.ready and state
    local claimable=self.available and ready and state.claimable or false
    self.badge.Visible=claimable
    if self.opened and claimable then self.promptedOn=math.floor(workspace:GetServerTimeNow()/Daily.DaySeconds) end
    self.launcherScale.Scale=math.min(1,math.max(.5,(self.gui.AbsoluteSize.X-32)/220))
    self.launcher.Position=self.gui.AbsoluteSize.Y<340 and UDim2.new(1,-236,1,-88) or UDim2.fromOffset(16,256)
    if not self.opened or self.reveal.active then return end

    local width=math.clamp(self.overlay.AbsoluteSize.X-24,280,1240)
    self.title.Size=UDim2.fromOffset(width-100,62)
    self.close.Position=UDim2.fromOffset(width-68,28)
    self.progress.TextSize=width<500 and 23 or 30
    self.rules.TextSize=width<500 and 18 or 20
    self.status.TextSize=width<500 and 18 or 20
    local function layout(label,top,minimum)
        local height=math.max(minimum,Text:GetTextSize(label.Text,label.TextSize,label.Font,Vector2.new(width-48,10000)).Y+8)
        label.Position=UDim2.fromOffset(24,top);label.Size=UDim2.fromOffset(width-48,height)
        return top+height
    end

    local claimed=data and data.daily.day or 0
    self.progress.Text=state and ("%d of %d days logged in"):format(math.min(state.loggedDays,Daily.Days),Daily.Days) or "Loading login progress…"
    local progressBottom=layout(self.progress,91,40)
    local headingTop=progressBottom+12
    self.forecast.Position=UDim2.fromOffset(24,headingTop)
    self.forecast.Size=UDim2.fromOffset(width-148,46)
    self.forecast.TextSize=width<330 and 14 or width<400 and 17 or 26
    self.back.Position=UDim2.fromOffset(width-116,headingTop)
    self.forward.Position=UDim2.fromOffset(width-68,headingTop)
    local gridTop=headingTop+56
    local trackHeight=cardHeight+16
    self.grid.Position=UDim2.fromOffset(24,gridTop)
    self.grid.Size=UDim2.fromOffset(width-48,trackHeight)
    if self.showNextOnRefresh and state then
        self.showNextOnRefresh=false
        self:showCurrent(state.day)
    end

    for day,card in self.cards do
        local repeatable=day==lastCard
        local earned=not repeatable and day<=claimed
        local current=state and day==math.min(state.day,lastCard)
        local unlocked=state and day<=state.loggedDays
        card.root:FindFirstChildOfClass("UIStroke").Color=earned and C.mint or current and C.purple or C.line
        card.status.Text=earned and "CLAIMED" or current and claimable and "READY TO CLAIM"
            or repeatable and "EACH LOGIN DAY" or unlocked and "UNLOCKED" or "UPCOMING"
        card.status.TextColor3=earned and C.mint or current and C.white or C.muted
    end

    local claimTop=layout(self.rules,gridTop+trackHeight+16,42)+10
    W.placeAction(self.claim,24,claimTop,width-48,64)
    self.claim.TextSize=width<500 and 23 or 28
    local active=claimable and not self.pending
    self.claim.Active=active==true;self.claim.Selectable=active==true;self.claim.AutoButtonColor=active==true
    self.claim.BackgroundColor3=active and C.purple or C.line
    self.claim.Text=self.pending and "Saving reward…" or active and ("Claim day %d"):format(state.day)
        or ready and "Rewards up to date" or "Loading rewards…"
    self.claim.NextSelectionUp=self.forward
    self.forward.NextSelectionDown=active and self.claim or self.close
    self.back.NextSelectionDown=self.forward.NextSelectionDown

    self.status.Text=self.message or not ready and (profile and profile.status or "Loading inventory…")
        or claimable and ("Rewards ready to claim: %d"):format(state.loggedDays-claimed)
        or state.unlockAt>workspace:GetServerTimeNow() and "Next login day in "..Shop.clock(state.unlockAt-workspace:GetServerTimeNow())
        or "Waiting to record today's login…"
    local height=layout(self.status,claimTop+76,46)+18
    self.panel.Position=UDim2.fromOffset(math.max(12,(self.overlay.AbsoluteSize.X-width)/2),math.max(12,(self.overlay.AbsoluteSize.Y-height)/2))
    self.panel.Size=UDim2.fromOffset(width,height)
    self.overlay.CanvasSize=UDim2.fromOffset(0,height+24)
end
function Menu:hideReveal()
    self.reveal:hide();self.revealLayer.Visible=false
    self.showNextOnRefresh=true;self:refresh()
    if self.opened and gamepad() then Gui.SelectedObject=self.close end
end
function Menu:showReward(reward,data)
    if not self.opened or not self.available then return end
    if not mobile then
        local screen=self.gui.AbsoluteSize
        self.revealPanel.Size=UDim2.fromOffset(math.min(900,math.max(300,screen.X-24)),screen.Y<560 and math.max(300,screen.Y-24) or 650)
    end
    self.revealLayer.Visible=true
    self.reveal:showDaily(reward,data)
end
function Menu:checkIn()
    if self.pending or self.reveal.active then return end
    local profile=self:profile()
    if not profile or not profile.ready or not profile.data then return end
    local state=Daily.status(profile.data)
    if not state.claimable then return end
    self.pending=true;self.message=nil;self:refresh()
    task.spawn(function()
        local ok,result=pcall(function() return self.remote:InvokeServer("checkIn","daily:"..(state.sequence+1)) end)
        self.pending=false
        if ok and result then
            self.message=result.ok and (result.dailyReward.kind=="pack" and (result.profile.data.daily.packDelivered
                and "Day 30 complete! Your Event Horizon pack is in your inventory." or "Day 30 complete! Your exclusive skin pack is reserved.")
                or "Reward saved to your inventory.") or result.message
            self:accept(result.profile)
            if result.ok and result.dailyReward then self:showReward(result.dailyReward,result.profile.data) end
        else self.message="Could not confirm the check-in. Reopen to check your saved progress.";self:refresh() end
        if self.opened and not self.reveal.active and gamepad() then Gui.SelectedObject=self.close end
    end)
end
function Menu:setAvailable(available)
    self.available=available;self.gui.Enabled=available
    if not available then self:setOpen(false) end
    self:refresh()
end
function Menu:setOpen(open)
    if open and (not self.available or Gui.MenuIsOpen) then return end
    if self.opened==open then return end
    if open and self.beforeOpen and self.beforeOpen()==false then return end
    if self.clear then self.clear() end
    self.opened=open;self.overlay.Visible=open;self.gui:SetAttribute("MenuOpen",open)
    if not self.controls then
        local module=player.PlayerScripts:FindFirstChild("PlayerModule")
        if module then local ok,value=pcall(function() return require(module):GetControls() end);if ok then self.controls=value end end
    end
    local core=game:GetService("StarterGui")
    if open then
        self.message=nil
        self.showNextOnRefresh=true
        self.overlay.CanvasPosition=Vector2.zero
        self.playerListWasEnabled=core:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList);core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        if self.controls then self.controls:Disable() end
        CAS:BindActionAtPriority("NOVA_DailyMovement",function() return Enum.ContextActionResult.Sink end,false,
            Enum.ContextActionPriority.High.Value+35,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
            Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D)
        Run:BindToRenderStep("NOVA_DailyMovement",Enum.RenderPriority.Last.Value+1,function()
            local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then humanoid:Move(Vector3.zero,false);humanoid.Jump=false end
        end)
        task.spawn(function()
            task.wait(.2)
            local ok,result=pcall(function() return self.remote:InvokeServer("read") end)
            if ok and result then self:accept(result.profile) end
        end)
    else
        self.reveal:hide();self.revealLayer.Visible=false
        CAS:UnbindAction("NOVA_DailyMovement");Run:UnbindFromRenderStep("NOVA_DailyMovement")
        if self.controls then self.controls:Enable() end
        if self.playerListWasEnabled~=nil then core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,self.playerListWasEnabled) end
    end
    self.launcherScale.Scale=math.min(1,math.max(.5,(self.gui.AbsoluteSize.X-32)/220))
    self:refresh()
    Gui.SelectedObject=gamepad() and (open and (self.claim.Selectable and self.claim or self.close) or self.available and self.launcher) or nil
end
return Menu
