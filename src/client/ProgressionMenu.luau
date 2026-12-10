local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Gui=game:GetService("GuiService")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local P=require(shared.Progression)
local Info=require(shared.ProgressionInfo)
local Packs=require(shared.PrestigePacks)
local PackMenu=require(script.Parent.PrestigePackMenu)
local PackReveal=require(script.Parent.PrestigePackReveal)
local PrestigeReveal=require(script.Parent.PrestigeReveal)
local Track=require(script.Parent.ProgressionTrack)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local C=W.colors
local Menu={}; Menu.__index=Menu
local bold=Enum.Font.GothamBold
local heavy=Enum.Font.GothamBlack

local function gamepad() return UIS.PreferredInput==Enum.PreferredInput.Gamepad end

local function wrapped(parent,name,y,height,size)
    local label=W.text(parent,name,0,y,360,height,"",size,C.muted,bold)
    label.TextWrapped=true; label.TextTruncate=Enum.TextTruncate.None
    return label
end

function Menu.read()
    local level,prestige,master=player:GetAttribute("Level"),player:GetAttribute("Prestige"),player:GetAttribute("PrestigeMaster")
    if level==nil or prestige==nil or master==nil then return nil end
    return {level=level,prestige=prestige,master=master,xp=player:GetAttribute("XP") or 0,totalXP=player:GetAttribute("TotalXP") or 0}
end

function Menu.new(gui,launcher,clear,beforeOpen)
    local self=setmetatable({gui=gui,launcher=launcher,clear=clear,beforeOpen=beforeOpen,selected=1},Menu)
    local overlay=W.box(gui,"ProgressionOverlay",0,0,0,0,C.ink,20)
    overlay.Size=UDim2.fromScale(1,1); overlay.BackgroundTransparency=.16; overlay.Active=true; overlay.Visible=false
    self.overlay=overlay

    local origin=W.box(overlay,"Origin",0,0,0,0)
    origin.Position=UDim2.fromScale(.5,.5)
    local fit=Instance.new("UIScale"); fit.Parent=origin
    local panel=W.box(origin,"Panel",0,0,960,549,C.panel)
    panel.AnchorPoint=Vector2.new(.5,.5); panel.Active=true
    Style.surface(panel,12)
    W.text(panel,"Title",24,18,380,36,"Your progression",30,C.white,heavy)
    self.level=W.text(panel,"Level",24,57,550,25,"",16,C.white,bold)
    self.lifetime=W.text(panel,"LifetimeXP",24,83,300,18,"",12,C.muted,bold)
    self.close=Style.button(panel,"Close",884,16,52,36,"×",false)
    self.close.TextSize=25
    self.previous=Style.button(panel,"PreviousPrestige",826,65,50,34,"‹",false)
    self.forward=Style.button(panel,"NextPrestige",886,65,50,34,"›",false)
    self.previous.TextSize=25; self.forward.TextSize=25

    self.track=Track.new(panel,function(index,activated)
        if self.opened and (activated or self.selected~=index) then self:select(index) end
    end)
    local detail=W.box(panel,"PrestigeDetails",24,297,350,221)
    self.detailTitle=W.text(detail,"Rank",0,0,350,30,"",22,C.white,heavy)
    self.requirement=wrapped(detail,"Requirement",30,34,16)
    self.after=wrapped(detail,"After",66,31,14)
    self.kept=wrapped(detail,"Kept",99,34,13)
    self.claim=Style.button(detail,"PrestigeAction",0,140,350,42,"",true)
    self.claim.TextSize=16
    self.hint=wrapped(detail,"Feedback",190,42,12)

    local pack=W.box(panel,"Pack",396,297,540,194)
    self.packMenu=PackMenu.new(pack,function() self:redeemPack() end)
    local function focusRank()
        Gui.SelectedObject=gamepad() and self.track.nodes[self.selected].button or nil
    end
    self.packReveal=PackReveal.new(gui,function()
        if self.opened then overlay.Visible=true; focusRank() end
    end)
    self.reveal=PrestigeReveal.new(gui,function()
        if self.opened then
            self:select(math.max(1,Info.current(Menu.read())))
            focusRank()
        end
    end)
    self.focusRank=focusRank

    local function resize()
        local view=overlay.AbsoluteSize
        local portrait=view.X<view.Y
        local width,height=portrait and 480 or 960,portrait and 723 or 549
        local margin=math.clamp(math.min(view.X,view.Y)*.035,12,24)
        fit.Scale=math.max(.01,math.min(1.55,(view.X-margin)/width,(view.Y-margin)/height))
        if self.portrait==portrait then return end
        self.portrait=portrait
        panel.Size=UDim2.fromOffset(width,height)
        self.close.Position=UDim2.fromOffset(width-76,16)
        self.previous.Position=UDim2.fromOffset(width-134,65)
        self.forward.Position=UDim2.fromOffset(width-74,65)
        self.level.Size=UDim2.fromOffset(portrait and 315 or 550,25)
        self.track.scroll.Position=UDim2.fromOffset(24,112)
        self.track.scroll.Size=UDim2.fromOffset(width-48,166)
        local detailWidth=portrait and 432 or 350
        detail.Size=UDim2.fromOffset(detailWidth,221)
        for _,label in {self.detailTitle,self.requirement,self.after,self.kept,self.hint} do
            label.Size=UDim2.fromOffset(detailWidth,label.Size.Y.Offset)
        end
        self.claim.Size=UDim2.fromOffset(detailWidth,42)
        pack.Position=UDim2.fromOffset(portrait and 24 or 396,portrait and 519 or 297)
        pack.Size=UDim2.fromOffset(portrait and 432 or 540,194)
        self.packMenu:layout(pack.Size.X.Offset)
    end
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    launcher.Activated:Connect(function() self:setOpen(not self.opened) end)
    self.close.Activated:Connect(function() self:setOpen(false) end)
    self.previous.Activated:Connect(function() self:select(self.selected-1) end)
    self.forward.Activated:Connect(function() self:select(self.selected+1) end)
    self.claim.Activated:Connect(function() self:activatePrestige() end)
    player.AttributeChanged:Connect(function() if self.opened then self:refresh() end end)
    gui:GetPropertyChangedSignal("Enabled"):Connect(function() if not gui.Enabled then self:setOpen(false) end end)
    Gui.MenuOpened:Connect(function() self:setOpen(false) end)
    CAS:BindActionAtPriority("NOVA_ProgressionBack",function(_,state)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then
            if self.packReveal.root then self.packReveal:hide(true)
            elseif self.reveal.active then self.reveal:hide(true)
            else self:setOpen(false) end
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+40,Enum.KeyCode.Escape,Enum.KeyCode.ButtonB)
    CAS:BindActionAtPriority("NOVA_ProgressionRanks",function(_,state,input)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin and not self.packReveal.root and not self.reveal.active then
            self:select(self.selected+(input.KeyCode==Enum.KeyCode.ButtonR1 and 1 or -1))
            focusRank()
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+40,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1)
    self:refresh()
    return self
end

function Menu:select(index)
    self.selected=math.clamp(index,1,#Packs.list)
    self.armed=false; self.message=nil; self.packMessage=nil
    self.track:select(self.selected)
    self:refresh()
end

function Menu:refresh()
    local data=Menu.read()
    local index=self.selected
    local ready=data~=nil and player:GetAttribute("ProgressionReady")==true
    local nextIndex=Info.next(data)
    local status=Info.status(data,index)
    local _,requirement=Info.requirement(index)
    self.level.Text=data and ("%s  ·  %d / %d XP"):format(P.label(data),data.xp,P.cost(data.level)) or "Loading progression…"
    if data and data.level==P.cap(data) then self.level.Text=P.label(data)..(data.master and "  ·  Max level" or "  ·  Ready to prestige") end
    self.lifetime.Text=data and ("%d lifetime XP"):format(data.totalXP) or ""
    self.detailTitle.Text=("%s  ·  %s"):format(Info.title(index),status)
    self.requirement.Text=requirement
    self.after.Text,self.kept.Text=Info.after(index)
    self.hint.Text=self.message or (not ready and player:GetAttribute("ProgressionStatus"))
        or self.armed and "Activate again to confirm your prestige." or ""

    local active=not self.busy and ready and Info.canClaim(data,index)
    self.claim.Active=active; self.claim.Selectable=active; self.claim.AutoButtonColor=active
    self.claim.BackgroundColor3=active and C.purple or C.line
    self.claim.Text=self.busy and "Prestiging…" or not ready and "Waiting for progression…"
        or index<=Info.current(data) and "Unlocked"
        or index~=nextIndex and "Previous prestige required"
        or not active and ("Reach level %d to prestige"):format(P.PrestigeLevel)
        or self.armed and "Confirm "..Info.title(index)
        or index==#Packs.list and "Become Prestige Master" or "Unlock "..Info.title(index)

    self.previous.Active=index>1; self.previous.Selectable=self.previous.Active
    self.forward.Active=index<#Packs.list; self.forward.Selectable=self.forward.Active
    self.previous.TextTransparency=self.previous.Active and 0 or .45
    self.forward.TextTransparency=self.forward.Active and 0 or .45
    self.track:status(data,index)
    if self.opened then
        if ready then
            local position,base=Info.trackPosition(data)
            if self.track.connection then
                self.track:target(position)
            else
                self.track:open(position,base,player:GetAttribute("ReducedEffects")==true,player:GetAttribute("LastViewedPrestige"))
                local viewed=shared:FindFirstChild("ProgressionViewed")
                if viewed then viewed:FireServer() end
            end
        end
        self.packMenu:update(index,data,self.packBusy,self.packMessage)
        if active then self.reveal:prepare({prestige=math.min(index-1,10),master=index==#Packs.list}) end
    end
    self:navigation()
end

function Menu:navigation()
    local nodes=self.track.nodes
    local down=self.claim.Selectable and self.claim or self.packMenu.redeem.Selectable and self.packMenu.redeem or self.close
    local selected=nodes[self.selected].button
    self.close.NextSelectionDown=selected
    for i,node in nodes do
        local button=node.button
        button.NextSelectionLeft=nodes[math.max(1,i-1)].button
        button.NextSelectionRight=nodes[math.min(#nodes,i+1)].button
        button.NextSelectionUp=self.close
        button.NextSelectionDown=down
    end
    self.claim.NextSelectionUp=selected
    self.claim.NextSelectionRight=self.packMenu.redeem.Selectable and self.packMenu.redeem or self.close
    self.packMenu.redeem.NextSelectionUp=selected
    self.packMenu.redeem.NextSelectionLeft=self.claim.Selectable and self.claim or self.close
end

function Menu:redeemPack()
    if self.packBusy or self.packReveal.root or not self.packMenu.redeem.Active then return end
    local index=self.selected
    local pack=Packs.list[index]
    self.packBusy=true; self.packMessage=nil; self:refresh()
    local ok,result=pcall(function()
        return shared:WaitForChild("InventoryRequest"):InvokeServer("redeemPrestige",pack.key)
    end)
    self.packBusy=false
    if self.opened and self.selected==index then
        if not ok or type(result)~="table" then self.packMessage="Redemption unavailable. Try again."
        elseif not result.ok then self.packMessage=result.message end
    end
    self:refresh()
    if ok and type(result)=="table" and result.redeemedPack==pack.key and self.opened and self.gui.Enabled and not self.reveal.active then
        self.overlay.Visible=false
        self.packReveal:show(pack)
    end
end

function Menu:activatePrestige()
    if self.busy or self.reveal.active or self.packReveal.root then return end
    local data=Menu.read()
    if not Info.canClaim(data,self.selected) or not player:GetAttribute("ProgressionReady") then return end
    if not self.armed then self.armed=true; self:refresh(); return end
    self.busy=true; self:refresh()
    local ok,message,unlocked=pcall(function() return shared:WaitForChild("Prestige"):InvokeServer() end)
    self.busy=false; self.armed=false
    self.message=ok and message or "Prestige unavailable. Please try again."
    self:refresh()
    if ok and type(unlocked)=="table" and Info.current(unlocked)==Info.current(data)+1 and self.opened and self.gui.Enabled and not self.packReveal.root then
        self.reveal:play(unlocked)
    end
end

function Menu:setOpen(open)
    if not open then
        self.reveal:hide(false)
        self.packReveal:hide(false)
    end
    if open and (not self.gui.Enabled or Gui.MenuIsOpen) then return end
    if (self.opened==true)==open then return end
    if open and self.beforeOpen and self.beforeOpen()==false then return end
    if self.clear then self.clear() end
    self.opened=open; self.armed=false; self.message=nil; self.packMessage=nil
    self.overlay.Visible=open
    self.gui:SetAttribute("MenuOpen",open)
    if not self.controls then
        local module=player.PlayerScripts:FindFirstChild("PlayerModule")
        if module then local ok,value=pcall(function() return require(module):GetControls() end); if ok then self.controls=value end end
    end
    if open then
        local data=Menu.read()
        local nextIndex=Info.next(data)
        self.selected=Info.canClaim(data,nextIndex) and nextIndex or math.max(1,Info.current(data))
        if self.controls then self.controls:Disable() end
        CAS:BindActionAtPriority("NOVA_ProgressionMovement",function() return Enum.ContextActionResult.Sink end,
            false,Enum.ContextActionPriority.High.Value+35,
            Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
            Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,
            Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D)
        -- Some Roblox clients manage touch and thumbstick controls without PlayerModule.
        Run:BindToRenderStep("NOVA_ProgressionMovement",Enum.RenderPriority.Last.Value+1,function()
            local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then humanoid:Move(Vector3.zero,false); humanoid.Jump=false end
        end)
    else
        self.track:close()
        CAS:UnbindAction("NOVA_ProgressionMovement")
        Run:UnbindFromRenderStep("NOVA_ProgressionMovement")
        if self.controls then self.controls:Enable() end
        Gui.SelectedObject=gamepad() and self.gui.Enabled and self.launcher or nil
    end
    self:refresh()
    if open then self.focusRank() end
end

return Menu
