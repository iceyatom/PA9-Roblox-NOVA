-- Lobby quest navigation and server-authoritative reward claims.
local Players=game:GetService("Players")
local Gui=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Run=game:GetService("RunService")
local Text=game:GetService("TextService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local Quests=require(shared.Quests)
local Catalog=require(shared.InventoryCatalog)
local SeasonOne=require(shared.SeasonOne)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local MobilePanel=require(script.Parent.MobilePanel)
local QuestBoard=require(script.Parent.QuestBoard)
local mobile=UIS.TouchEnabled
local Reveal=require(script.Parent.ShopReveal)
local C=W.colors
local Menu={};Menu.__index=Menu
local tabs={{id="challenges",name="Challenges"},{id="career",name="Career"},{id="expert",name="Expert"}}
local function gamepad() return UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" end
local function label(parent,name,value,size,color)
    local text=W.text(parent,name,0,0,0,0,value,size,color,Enum.Font.GothamBold)
    text.TextWrapped=true;text.TextTruncate=Enum.TextTruncate.None
    return text
end
local function rect(object,x,y,w,h) object.Position=UDim2.fromOffset(x,y);object.Size=UDim2.fromOffset(w,h) end
local function rewardsReady(view,id)
    local ready=0
    if not view then return ready end
    local sections=id=="challenges" and {view.daily,view.weekly} or {view[id]}
    for _,section in sections do
        if section.bonusKey then ready+=1 end
        for _,row in section.list or section do
            if row.complete and not row.claimed then ready+=1 end
        end
    end
    return ready
end
local function rewardLines(reward)
    local lines={("%s XP"):format(Quests.commas(reward.xp))}
    local boosts={}
    for _,entry in reward.items or {} do
        local item=Catalog.byId[entry.id]
        if entry.id==SeasonOne.id then
            table.insert(lines,("%s Season 1 Crates"):format(Quests.commas(entry.quantity)))
        elseif item and item.tokenKind then
            table.insert(boosts,("2× %s (%dm)"):format(item.tokenKind=="xp" and "XP" or "Crates",item.minutes))
        end
    end
    if #boosts>0 then table.insert(lines,table.concat(boosts," · ")) end
    return lines
end
function Menu.new(playerGui,clear,beforeOpen,getProfile)
    local self=setmetatable({available=true,opened=false,clear=clear,beforeOpen=beforeOpen,getProfile=getProfile,tab=1,message=""},Menu)
    local gui=Instance.new("ScreenGui");gui.Name="NOVAQuests";gui.ResetOnSpawn=false;gui.DisplayOrder=5
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=playerGui;self.gui=gui
    self.launcher=W.button(gui,"QuestsButton",16,416,220,72,"Quests",false)
    self.launcher.BackgroundColor3=C.panel;self.launcher.Font=Enum.Font.GothamBlack;self.launcher.TextSize=26
    Style.surface(self.launcher,10)
    self.launcherScale=Instance.new("UIScale");self.launcherScale.Parent=self.launcher
    -- Count of rewards waiting to be claimed.
    self.badge=W.text(self.launcher,"Ready",178,20,32,32,"",18,C.ink,Enum.Font.GothamBlack)
    self.badge.BackgroundTransparency=0;self.badge.BackgroundColor3=C.mint;self.badge.TextXAlignment=Enum.TextXAlignment.Center
    self.badge.ZIndex=6;self.badge.Visible=false;W.round(self.badge)
    local overlay=Instance.new("ScrollingFrame");overlay.Name="QuestsOverlay";overlay.Size=UDim2.fromScale(1,1)
    overlay.ZIndex=20;overlay.BackgroundColor3=C.ink;overlay.BackgroundTransparency=.26;overlay.BorderSizePixel=0
    overlay.ScrollBarThickness=4;overlay.ScrollBarImageColor3=C.purple;overlay.ScrollingDirection=Enum.ScrollingDirection.Y
    overlay.Active=true;overlay.Visible=false;overlay.Parent=gui;self.overlay=overlay
    self.panel=W.box(overlay,"Panel",0,0,1240,700,W.rgb("141927"));self.panel.Active=true;Style.surface(self.panel,15)
    self.title=label(self.panel,"Title","Quests",36,C.white);self.title.Font=Enum.Font.GothamBlack
    self.close=Style.button(overlay,"Close",0,0,48,44,"×",false);self.close.TextSize=28;self.close.ZIndex=8
    overlay:GetPropertyChangedSignal("CanvasPosition"):Connect(function() self:positionClose() end)
    self.summary=label(self.panel,"Summary","",20,C.mint)
    self.tabs={}
    for i,tab in tabs do
        local button=Style.button(self.panel,"Tab"..i,0,0,0,48,tab.name,false);button.TextSize=22
        button.Activated:Connect(function() self:setTab(i) end);self.tabs[i]=button
    end
    self.board=QuestBoard.new(self.panel)
    local function syncRewardMotion()
        self.board:setMotion(self.overlay.Visible and player:GetAttribute("ReducedEffects")~=true)
    end
    self.syncRewardMotion=syncRewardMotion
    self.overlay:GetPropertyChangedSignal("Visible"):Connect(syncRewardMotion)
    player:GetAttributeChangedSignal("ReducedEffects"):Connect(syncRewardMotion)
    self.claim=function(action,key) self:requestClaim(action,key) end
    self.note=label(self.panel,"Note","",18,C.muted)
    self.revealLayer=W.box(gui,"QuestCelebration",0,0,0,0,C.ink,40)
    self.revealLayer.Size=UDim2.fromScale(1,1);self.revealLayer.BackgroundTransparency=.08
    self.revealLayer.Active=true;self.revealLayer.Visible=false
    local revealPanel=W.box(self.revealLayer,"Panel",0,0,900,650,C.ink)
    revealPanel.AnchorPoint=Vector2.new(.5,.5);revealPanel.Position=UDim2.fromScale(.5,.5)
    revealPanel.ClipsDescendants=true;Style.surface(revealPanel,12)
    if mobile then MobilePanel.attach(self.revealLayer,revealPanel) end
    self.reveal=Reveal.new(revealPanel,function() self:hideReveal() end)
    self.launcher.Activated:Connect(function() self:setOpen(not self.opened) end)
    self.close.Activated:Connect(function() self:setOpen(false) end)
    Gui.MenuOpened:Connect(function() self:setOpen(false) end)
    Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function()
        local selected=Gui.SelectedObject
        if not self.opened or not selected then return end
        if self.reveal.active then
            if not selected:IsDescendantOf(revealPanel) then Gui.SelectedObject=nil end
        elseif not selected:IsDescendantOf(self.overlay) then Gui.SelectedObject=self.close
        elseif gamepad() and selected~=self.close then
            local top=selected.AbsolutePosition.Y-self.overlay.AbsolutePosition.Y
            local bottom=top+selected.AbsoluteSize.Y
            local window=self.overlay.AbsoluteWindowSize.Y
            local delta=math.min(0,top-12)+math.max(0,bottom-window+12)
            if delta~=0 then self.overlay.CanvasPosition=Vector2.new(0,math.max(0,self.overlay.CanvasPosition.Y+delta)) end
        end
    end)
    CAS:BindActionAtPriority("NOVA_QuestsClose",function(_,state)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then
            if self.reveal.active then self:hideReveal() else self:setOpen(false) end
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.Escape,Enum.KeyCode.ButtonB)
    CAS:BindActionAtPriority("NOVA_QuestsTabs",function(_,state,input)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin and not self.reveal.active then
            self:setTab((self.tab-1+(input.KeyCode==Enum.KeyCode.ButtonL1 and -1 or 1))%#tabs+1)
            Gui.SelectedObject=self.tabs[self.tab]
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1)
    shared:WaitForChild("InventoryState").OnClientEvent:Connect(function(profile)
        if not self.latest or profile.version>=self.latest.version then self.latest=profile end;self:refresh()
    end)
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if self.reveal.active then self:hideReveal() else self:refresh() end
    end)
    -- Countdown text ticks every second; rows rebuild only when a reset passes.
    task.spawn(function()
        while gui.Parent do
            task.wait(1)
            local view=self:view()
            if view and (view.daily.period~=self.shownDaily or view.weekly.period~=self.shownWeekly) then self:refresh()
            elseif self.opened then self.board:updateTimers() end
        end
    end)
    self:refresh()
    return self
end
function Menu:profile()
    local profile=self.getProfile and self.getProfile()
    return profile and (not self.latest or profile.version>self.latest.version) and profile or self.latest or profile
end
function Menu:view()
    local profile=self:profile()
    local data=profile and profile.ready and profile.data
    return data and data.quests and Quests.view(data.quests,data.stats,os.time(),data.owned) or nil
end
function Menu:hideReveal()
    self.reveal:hide();self.revealLayer.Visible=false
    self.overlay.Visible=self.opened
    self:refresh()
    if gamepad() and self.opened then Gui.SelectedObject=self.firstRow or self.close end
end
function Menu:showBonus(reward)
    if not mobile then
        local screen=self.gui.AbsoluteSize
        self.reveal.panel.Size=UDim2.fromOffset(math.min(900,math.max(300,screen.X-24)),screen.Y<560 and math.max(300,screen.Y-24) or 650)
    end
    self.overlay.Visible=false;self.revealLayer.Visible=true
    self.reveal:show({owned=reward.owned},{
        product={id="quest:"..reward.kind,section="crates",quantity=reward.quantity},
        title=reward.kind=="daily" and "DAILY CHALLENGES COMPLETE" or "WEEKLY CHALLENGES COMPLETE",
        headline=("%d SEASON 1 CRATES"):format(reward.quantity),
        note=("Added to inventory. You now own %s."):format(Quests.commas(reward.owned)),
    })
end
function Menu:requestClaim(action,key)
    if self.busy or self.reveal.active then return end
    self.busy=action;self.message="Claiming…";self:refresh()
    task.spawn(function()
        local ok,response=pcall(function() return shared.InventoryRequest:InvokeServer(action,key) end)
        self.busy=false
        if ok and response.profile and (not self.latest or response.profile.version>=self.latest.version) then self.latest=response.profile end
        if ok and response.ok and response.questSet then
            self.message=("Added %d Season 1 Crates to your inventory."):format(response.questSet.quantity)
            if self.opened then self:showBonus(response.questSet) end
        elseif ok and response.ok and response.quest then
            self.message=("Claimed %s from %s."):format(table.concat(rewardLines(response.quest)," + "),response.quest.title)
        else self.message=ok and response.message or "Could not reach the server. Try again." end
        self:refresh()
        if gamepad() and self.opened and not self.reveal.active then Gui.SelectedObject=self.firstRow or self.close end
    end)
end
function Menu:setTab(tab)
    if self.tab==tab then return end
    self.tab=tab
    self.overlay.CanvasPosition=Vector2.zero
    self.message=""
    self:refresh()
end
function Menu:positionClose()
    if not self.closeX then return end
    self.close.Position=UDim2.fromOffset(self.closeX,math.max(self.closeY,self.overlay.CanvasPosition.Y+6))
end
function Menu:refresh()
    if not self.note or self.reveal.active then return end
    local view=self:view()
    self.launcherScale.Scale=math.min(1,math.max(.5,(self.gui.AbsoluteSize.X-32)/220))
    self.launcher.Position=self.gui.AbsoluteSize.Y<500 and UDim2.new(1,-236,1,-248) or UDim2.fromOffset(16,416)
    self.badge.Visible=view~=nil and view.ready>0
    self.badge.Text=view and tostring(math.min(view.ready,99)) or ""
    self.shownDaily=view and view.daily.period;self.shownWeekly=view and view.weekly.period
    if not self.opened then return end
    local viewport=self.overlay.AbsoluteSize
    if viewport.X<220 then return end
    local profile=self:profile()
    local short=viewport.Y<450
    local margin=(viewport.X<620 or short) and 10 or 20
    local width=math.min(1240,viewport.X-2*margin)
    local pad=width<620 and 12 or short and 16 or 24
    local inner=width-2*pad
    local compact=width<620
    local inline=short and width>=620
    rect(self.title,pad,short and 4 or 10,inline and 162 or width-2*pad-60,short and 48 or 55)
    self.title.TextSize=(compact or short) and 38 or 48
    self.closeX=(viewport.X+width)/2-pad-48
    self.closeY=margin+(short and 6 or 14)
    self:positionClose()
    self.summary.Text=not view and (profile and profile.status or "Loading quests…")
        or view.autoXP>0 and ("+%s XP granted from expired quests"):format(Quests.commas(view.autoXP))
        or view.ready>0 and ("%d reward%s ready to claim"):format(view.ready,view.ready==1 and "" or "s")
        or "Unclaimed rotation rewards are granted at reset."
    local size=(compact or short) and 17 or 20
    self.summary.TextSize=size
    local summaryWidth=inline and inner-231 or inner
    local summaryHeight=math.max(24,Text:GetTextSize(self.summary.Text,size,self.summary.Font,Vector2.new(summaryWidth,10000)).Y+4)
    local summaryY=inline and 14 or short and 53 or 65
    rect(self.summary,inline and pad+171 or pad,summaryY,summaryWidth,summaryHeight)
    local tabY=inline and math.max(53,summaryY+summaryHeight+5) or summaryY+summaryHeight+7
    local gap=compact and 6 or 10
    local tabWidth=(inner-gap*(#tabs-1))/#tabs
    for index,tab in self.tabs do
        local ready=rewardsReady(view,tabs[index].id)
        tab.Text=ready>0 and ("%s (%d)"):format(tabs[index].name,ready) or tabs[index].name
        local fontSize=compact and 19 or 23
        local textWidth=Text:GetTextSize(tab.Text,fontSize,tab.Font,Vector2.new(1000,44)).X
        tab.TextSize=math.min(fontSize,math.floor(fontSize*(tabWidth-8)/math.max(1,textWidth)))
        rect(tab,pad+(index-1)*(tabWidth+gap),tabY,tabWidth,48)
        tab.BackgroundColor3=self.tab==index and W.rgb("613adb") or W.rgb("272f46")
    end
    local selected=Gui.SelectedObject
    local selectedKey=selected and selected:GetAttribute("QuestKey")
    local top=tabY+(short and 55 or 61)
    local height=self.board:render(tabs[self.tab].id,view,inner,short,self.busy,self.claim)
    rect(self.board.root,pad,top,inner,height)
    self.syncRewardMotion()
    self.firstRow=self.board.first
    self.note.Text=self.message~="" and self.message
        or "Duels count when they finish. Quest XP is excluded from Double XP boosts."
    self.note.TextColor3=self.message~="" and C.white or C.muted
    self.note.TextSize=size
    local noteHeight=math.max(32,Text:GetTextSize(self.note.Text,size,self.note.Font,Vector2.new(inner,10000)).Y+6)
    local noteY=top+height+8
    rect(self.note,pad,noteY,inner,noteHeight)
    local panelHeight=noteY+noteHeight+pad
    rect(self.panel,(viewport.X-width)/2,margin,width,panelHeight)
    self.overlay.CanvasSize=UDim2.fromOffset(0,panelHeight+2*margin)
    if selectedKey and self.board.actions[selectedKey] then Gui.SelectedObject=self.board.actions[selectedKey] end
end
function Menu:setAvailable(available)
    self.available=available;self.gui.Enabled=available;if not available then self:setOpen(false) end
end
function Menu:setOpen(open)
    if open and (not self.available or Gui.MenuIsOpen) or self.opened==open then return end
    if open and self.beforeOpen and self.beforeOpen()==false then return end
    if self.clear then self.clear() end
    self.opened=open;self.overlay.Visible=open;self.gui:SetAttribute("MenuOpen",open)
    if not self.controls then
        local module=player.PlayerScripts:FindFirstChild("PlayerModule")
        if module then local ok,value=pcall(function() return require(module):GetControls() end);if ok then self.controls=value end end
    end
    local core=game:GetService("StarterGui")
    if open then
        self.overlay.CanvasPosition=Vector2.zero;self.message=""
        -- Open on the first tab that has something to claim.
        local view=self:view()
        for i,tab in tabs do
            if rewardsReady(view,tab.id)>0 then self.tab=i;break end
        end
        self.playerListWasEnabled=core:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList);core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        if self.controls then self.controls:Disable() end
        CAS:BindActionAtPriority("NOVA_QuestsMovement",function() return Enum.ContextActionResult.Sink end,false,
            Enum.ContextActionPriority.High.Value+35,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
            Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D)
        Run:BindToRenderStep("NOVA_QuestsMovement",Enum.RenderPriority.Last.Value+1,function()
            local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid");if humanoid then humanoid:Move(Vector3.zero,false);humanoid.Jump=false end
        end)
        task.spawn(function()
            task.wait(.2)
            local ok,response=pcall(function() return shared.InventoryRequest:InvokeServer("read") end)
            if ok and response.profile and (not self.latest or response.profile.version>=self.latest.version) then self.latest=response.profile;self:refresh() end
        end)
    else
        self.reveal:hide();self.revealLayer.Visible=false
        CAS:UnbindAction("NOVA_QuestsMovement");Run:UnbindFromRenderStep("NOVA_QuestsMovement")
        if self.controls then self.controls:Enable() end
        if self.playerListWasEnabled~=nil then core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,self.playerListWasEnabled) end
        -- The automatic-claim notice has been seen once; clear it for next time.
        local view=self:view()
        if view and view.autoXP>0 then
            task.spawn(function() pcall(function() shared.InventoryRequest:InvokeServer("ackQuests","auto") end) end)
        end
    end
    self:refresh();Gui.SelectedObject=gamepad() and (open and (self.firstRow or self.close) or self.available and self.launcher) or nil
end
return Menu
