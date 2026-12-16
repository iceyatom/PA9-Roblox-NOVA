local CAS=game:GetService("ContextActionService")
local Gui=game:GetService("GuiService")
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local shared=game.ReplicatedStorage.NOVA
local Catalog=require(shared.InventoryCatalog)
local Inventory=require(shared.Inventory)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local Path=require(script.Parent.TutorialPath)

local player=Players.LocalPlayer
local purple=W.rgb("bc91ff")
local white=W.rgb("f5edff")
local inbox=W.rgb("251640")
local shade=W.rgb("10091e")
local Tutorial={}
Tutorial.__index=Tutorial
local skipAction="NOVA_SkipFirstTimeTutorial"
local menuAction="NOVA_FirstTimeTutorialMenuInput"
local movementAction="NOVA_FirstTimeTutorialMovement"
local stage={
    dailyMenu={"Claim your free crate","Open Daily check-in to collect your Day 1 reward."},
    claim={"Claim your free crate","Claim Day 1 to get a Season 1 Crate."},
    dailyReveal={"Your crate is ready","Continue after the reward reveal."},
    dailyClose={"Your crate is ready","Close Daily check-in to return to the lobby."},
    inventory={"Find your crate","Open Inventory to see your rewards."},
    crates={"Find your crate","Choose the Crates tab."},
    crate={"Find your crate","Select your Season 1 Crate."},
    open={"Open your crate","Choose Open 1 to reveal your reward."},
    opening={"Open your crate","Your crate is opening."},
    reward={"See what you got","Choose Continue when you’re ready."},
    leave={"Crate opened","Close Inventory to return to the lobby."},
    progression={"Explore Progression","Select your player card to open Progression."},
    preview={"Explore the Prestiges","Use the right arrow to preview Prestige 1 and its skin pack."},
    previewNext={"Each Prestige has a pack","Reach a Prestige to claim its pack. Preview Prestige 2 next."},
    back={"Return to Prestige Zero","Use the left arrow to go back to Prestige 0 for your free pack."},
    redeem={"Claim your Prestige Zero pack","Choose Redeem pack to add all four cosmetics to your inventory."},
    redeeming={"Claiming your pack","Waiting for your rewards…"},
    packReveal={"Prestige Zero pack claimed","Check out your new cosmetics, then choose Continue."},
    progressionClose={"Ready for your first duel","Close Progression to follow the purple arrows."},
    dismiss={"Back to the walkthrough","Close this panel to continue."},
    match={"Play your first 1v1","Follow the purple arrows to the pad. Finish a duel to complete the tutorial."},
}

local function rect(node,x,y,w,h)
    node.Position=UDim2.fromOffset(x,y);node.Size=UDim2.fromOffset(w,h)
end

local function visible(node)
    local ancestor=node
    while ancestor do
        if ancestor:IsA("GuiObject") and not ancestor.Visible then return false end
        if ancestor:IsA("ScreenGui") then return ancestor.Enabled end
        ancestor=ancestor.Parent
    end
    return false
end

local function targetBounds(node,size)
    if not node or not visible(node) or node.AbsoluteSize.X<=0 or node.AbsoluteSize.Y<=0 then return end
    local a=node.AbsolutePosition
    local b=a+node.AbsoluteSize
    local ancestor=node.Parent
    while ancestor and not ancestor:IsA("ScreenGui") do
        if ancestor:IsA("GuiObject") and ancestor.ClipsDescendants then
            local start=ancestor.AbsolutePosition
            local stop=start+(ancestor:IsA("ScrollingFrame") and ancestor.AbsoluteWindowSize or ancestor.AbsoluteSize)
            a=Vector2.new(math.max(a.X,start.X),math.max(a.Y,start.Y))
            b=Vector2.new(math.min(b.X,stop.X),math.min(b.Y,stop.Y))
        end
        ancestor=ancestor.Parent
    end
    a=Vector2.new(math.max(0,a.X),math.max(0,a.Y))
    b=Vector2.new(math.min(size.X,b.X),math.min(size.Y,b.Y))
    if b.X-a.X<14 or b.Y-a.Y<14 then return end
    return a,b
end

local function blocker(parent,name)
    -- Absorb input without the hover and click sounds attached by W.button.
    local button=Instance.new("TextButton")
    button.Name=name;button.Text="";button.BorderSizePixel=0
    button.Size=UDim2.fromOffset(0,0)
    button.ZIndex=1;button.BackgroundColor3=shade
    button.AutoButtonColor=false;button.Selectable=false;button.Active=true
    button.Parent=parent
    return button
end

local function revealContinue(reveal)
    return reveal.overlay and reveal.overlay:FindFirstChild("Continue")
end

function Tutorial.new(playerGui,daily,inventory,progression,mobileLobby,openMenu)
    local self=setmetatable({daily=daily,inventory=inventory,progression=progression,mobileLobby=mobileLobby,openMenu=openMenu,
        inLobby=true,elapsed=0},Tutorial)
    local gui=Instance.new("ScreenGui")
    gui.Name="NOVAFirstTimeTutorial";gui.ResetOnSpawn=false;gui.DisplayOrder=70;gui.Enabled=false
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=playerGui;self.gui=gui
    self.masks={}
    for i=1,4 do
        local panel=blocker(gui,"Dim"..i)
        panel.BackgroundTransparency=.36
        self.masks[i]=panel
    end
    self.cover=blocker(gui,"InputCover")
    self.cover.Size=UDim2.fromScale(1,1);self.cover.BackgroundTransparency=1
    self.outline=W.box(gui,"Spotlight",0,0,0,0,nil,2)
    W.stroke(self.outline,purple,3);Style.round(self.outline,9)
    local bubble=W.box(gui,"Tooltip",0,0,0,0,inbox,3)
    bubble.Active=true
    W.stroke(bubble,purple,2);Style.round(bubble,13)
    self.bubble=bubble
    self.title=W.text(bubble,"Title",0,0,0,0,"",21,white,Enum.Font.GothamBlack)
    self.detail=W.text(bubble,"Detail",0,0,0,0,"",16,white,Enum.Font.Gotham)
    self.detail.TextWrapped=true;self.detail.TextTruncate=Enum.TextTruncate.None
    self.skip=Style.button(bubble,"Skip",0,0,0,0,"Skip tutorial",false)
    self.skip.TextSize=14;self.skip.BackgroundColor3=W.rgb("4b2a81")
    -- Gamepad players skip with X while retaining focus inside the highlighted menu.
    self.skip.Selectable=false
    self.skip.Activated:Connect(function() self:skipTutorial() end)
    CAS:BindActionAtPriority(skipAction,function(_,state)
        if not gui.Enabled or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then self:skipTutorial() end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+50,Enum.KeyCode.ButtonX)
    CAS:BindActionAtPriority(menuAction,function(_,_,input)
        if not gui.Enabled or self.key=="match" then return Enum.ContextActionResult.Pass end
        if input.KeyCode==Enum.KeyCode.ButtonA and self.allowedTarget and Gui.SelectedObject==self.allowedTarget then
            return Enum.ContextActionResult.Pass
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+50,Enum.KeyCode.ButtonA,Enum.KeyCode.ButtonB,
        Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1,Enum.KeyCode.Escape,Enum.KeyCode.Tab)
    self.selectionConnection=Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function() self:restrictSelection() end)
    self.inputConnection=UIS.LastInputTypeChanged:Connect(function() self:restrictSelection() end)
    self.stateConnection=Run.Heartbeat:Connect(function(dt)
        self.elapsed+=dt
        if self.elapsed<.05 then return end
        self.elapsed=0
        self:update()
    end)
    gui.Destroying:Once(function() self:finish() end)
    return self
end

function Tutorial:setLobby(inLobby)
    self.inLobby=inLobby
    if not inLobby then
        self:lockMovement(false)
        self.gui.Enabled=false
        if self.path then self.path:hide() end
    end
end

function Tutorial:finish()
    if self.done then return end
    self.done=true;self.gui.Enabled=false
    self:lockMovement(false)
    self.stateConnection:Disconnect()
    self.selectionConnection:Disconnect();self.inputConnection:Disconnect()
    CAS:UnbindAction(skipAction)
    CAS:UnbindAction(menuAction)
    if self.path then self.path.folder:Destroy();self.path=nil end
end

function Tutorial:lockMovement(locked)
    if self.movementLocked==locked then return end
    self.movementLocked=locked
    if not locked then Run:UnbindFromRenderStep(movementAction);return end
    Run:BindToRenderStep(movementAction,Enum.RenderPriority.Last.Value+2,function()
        local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid:Move(Vector3.zero,false);humanoid.Jump=false end
    end)
end

function Tutorial:requestWalk()
    local now=os.clock()
    if self.walkReady or self.walkPending or now<(self.nextWalkRequest or 0) then return end
    self.walkPending=true;self.nextWalkRequest=now+.6
    task.spawn(function()
        local ok,response=pcall(function() return self.inventory.remote:InvokeServer("tutorialWalk","ready") end)
        self.walkPending=false
        if ok and response.ok then self.walkReady=true end
    end)
end

function Tutorial:activeProfile()
    local profile=self.inventory.profile
    local data=profile and profile.data
    return not self.done and self.inLobby and not Gui.MenuIsOpen and data and not data.tutorialEnded and data or nil
end

function Tutorial:allowsMenu(menu)
    local data=self:activeProfile()
    if not data then return true end
    local key=self:target(data,nil)
    return key=="dailyMenu" and menu==self.daily or key=="inventory" and menu==self.inventory
        or key=="progression" and menu==self.progression
end

function Tutorial:allowsDrawer(toggle)
    local data=self:activeProfile()
    if not data then return true end
    local _,target=self:target(data,self.openMenu())
    return target==toggle
end

function Tutorial:skipTutorial()
    if self.pending or self.done or not self.gui.Enabled then return end
    if not self.confirm then self.confirm=true;return end
    self.pending=true;self.saveError=false
    task.spawn(function()
        local ok,response=pcall(function() return self.inventory.remote:InvokeServer("skipTutorial","confirmed") end)
        self.pending=false
        if ok and response.profile then self.inventory:accept(response.profile) end
        if ok and response.ok then self:finish()
        else self.saveError=true end
    end)
end

function Tutorial:launcher(menu)
    if visible(menu.launcher) then return menu.launcher end
    local left=self.mobileLobby and self.mobileLobby.SafeArea.Left
    return left and left.Toggle or menu.launcher
end

function Tutorial:target(data,currentMenu)
    local daily,inventory=self.daily,self.inventory
    local progression=self.progression
    if currentMenu and currentMenu~=daily and currentMenu~=inventory and currentMenu~=progression then
        return "dismiss",currentMenu.close
    end
    if progression.opened then
        local reveal=progression.packReveal.root
        if reveal then return "packReveal",reveal:FindFirstChild("Continue",true) end
        if progression.packBusy then return "redeeming" end
        if not Inventory.tutorialCrateStepDone(data) then return "dismiss",progression.close end
        if Inventory.tutorialPackOwned(data) then return "progressionClose",progression.close end
        -- Remember the preview on the way back through Prestige 1.
        if progression.selected>=3 then self.previewed=true end
        if not self.previewed then
            return progression.selected==1 and "preview" or "previewNext",progression.forward
        end
        if progression.selected>1 then return "back",progression.previous end
        return "redeem",progression.packMenu.redeem
    end
    if daily.opened and daily.reveal.active then return "dailyReveal",revealContinue(daily.reveal) end
    if inventory.opened and inventory.reveal.active then return "reward",revealContinue(inventory.reveal) end
    if inventory.opened then
        if inventory.retirementNotice.root.Visible then return "dismiss",inventory.retirementNotice.button end
        if inventory.focus.root then return "dismiss",inventory.focus.root.Panel.ClosePreview end
        if inventory.contents.root then return "dismiss",inventory.contents.closeButton end
    end
    if data.daily.day==0 then
        if daily.opened then return "claim",daily.claim,daily.overlay end
        if inventory.opened then return "dismiss",inventory.close,inventory.overlay end
        return "dailyMenu",not currentMenu and self:launcher(daily)
    end
    if Inventory.tutorialCrateStepDone(data) then
        if inventory.opened then return "leave",inventory.close,inventory.overlay end
        if daily.opened then return "dailyClose",daily.close,daily.overlay end
        if not Inventory.tutorialPackOwned(data) then
            local button=self:launcher(progression)
            return "progression",button,button:FindFirstAncestorWhichIsA("ScrollingFrame")
        end
        return "match"
    end
    if daily.opened then return "dailyClose",daily.close,daily.overlay end
    if not inventory.opened then return "inventory",not currentMenu and self:launcher(inventory) end
    if inventory.busy then return "opening" end
    if inventory.category~=#Catalog.categories then return "crates",inventory.tabs[#Catalog.categories],inventory.overlay end
    if inventory.selected~=Catalog.rewardCrateId then return "crate",inventory.scroll:FindFirstChild(Catalog.rewardCrateId),inventory.scroll end
    return "open",inventory.action,inventory.overlay
end

function Tutorial:focusTarget(target,scroll)
    if not target or not visible(target) then return end
    if scroll and scroll.ScrollingEnabled and scroll.AbsoluteCanvasSize.Y>scroll.AbsoluteWindowSize.Y then
        local top=target.AbsolutePosition.Y-scroll.AbsolutePosition.Y
        local bottom=top+target.AbsoluteSize.Y
        local delta=math.min(0,top-12)+math.max(0,bottom-scroll.AbsoluteWindowSize.Y+12)
        if delta~=0 then scroll.CanvasPosition=Vector2.new(scroll.CanvasPosition.X,math.max(0,scroll.CanvasPosition.Y+delta)) end
    end
end

function Tutorial:restrictSelection()
    if not self.gui.Enabled then return end
    local target=self.allowedTarget
    local desired=target and target.Selectable and UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" and target or nil
    if Gui.SelectedObject~=desired then Gui.SelectedObject=desired end
end

function Tutorial:draw(key,target,size)
    local a,b=targetBounds(target,size)
    self.allowedTarget=a and target:IsA("GuiButton") and target.Active and target.Interactable and target or nil
    -- With no actionable control, block input without obscuring the reward animation.
    -- The route to the pad leaves Roblox's touch movement controls available.
    self.cover.Visible=not self.allowedTarget and key~="match"
    if a then
        rect(self.masks[1],0,0,size.X,a.Y)
        rect(self.masks[2],0,b.Y,size.X,size.Y-b.Y)
        rect(self.masks[3],0,a.Y,a.X,b.Y-a.Y)
        rect(self.masks[4],b.X,a.Y,size.X-b.X,b.Y-a.Y)
        rect(self.outline,a.X,a.Y,b.X-a.X,b.Y-a.Y)
    end
    for _,mask in self.masks do mask.Visible=a~=nil end
    self.outline.Visible=a~=nil
    local width=math.min(370,size.X-20)
    local short=size.Y<420
    local height=short and 111 or 124
    local x=a and math.clamp((a.X+b.X-width)/2,10,size.X-width-10) or (size.X-width)/2
    local y=key=="match" and 16 or math.max(10,size.Y-height-14)
    if a and size.Y-b.Y>=height+18 then y=b.Y+10
    elseif a and a.Y>=height+18 then y=a.Y-height-10
    elseif a and size.X-b.X>=width+18 then x=b.X+10;y=math.clamp(a.Y,10,size.Y-height-10)
    elseif a and a.X>=width+18 then x=a.X-width-10;y=math.clamp(a.Y,10,size.Y-height-10)
    elseif a then
        -- On very short displays keep the button itself available even if the bubble overlaps its surroundings.
        height=88;y=a.Y>=height+10 and a.Y-height-6 or math.min(b.Y+6,size.Y-height-6)
    end
    rect(self.bubble,x,y,width,height)
    rect(self.title,12,4,width-24,28)
    rect(self.detail,12,31,width-24,height-64)
    rect(self.skip,width-160,height-31,152,24)
    self.title.TextSize=height<100 and 18 or 21
    self.detail.TextSize=height<100 and 14 or 16
    self.title.Text=stage[key][1]
    self.detail.Text=self.saveError and "Couldn’t save your choice. Select Confirm skip to try again." or stage[key][2]
    local gamepad=UIS:GetLastInputType().Name:sub(1,7)=="Gamepad"
    self.skip.Text=self.pending and "Saving…" or (gamepad and "X  ·  " or "")..(self.confirm and "Confirm skip" or "Skip tutorial")
end

function Tutorial:update()
    local profile=self.inventory.profile
    local data=profile and profile.data
    if data and data.tutorialEnded then self:finish();return end
    self:lockMovement(self.inLobby and data~=nil and not self.walkReady)
    local size=self.gui.AbsoluteSize
    if self.done or not self.inLobby or not profile or not data or Gui.MenuIsOpen or size.X<220 or size.Y<180 then
        self.gui.Enabled=false
        if self.path then self.path:hide() end
        return
    end
    local current=self.openMenu()
    local key,target,scroll=self:target(data,current)
    local stepChanged=self.key~=key or self.lastTarget~=target
    if stepChanged then
        self.key=key;self.lastTarget=target
        self:focusTarget(target,scroll)
    end
    self.gui.Enabled=true;self.gui:SetAttribute("Step",key)
    self:draw(key,target,size)
    self:restrictSelection()
    if key=="match" and not current then self:requestWalk() end
    local root=key=="match" and not current and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if root then
        self.path=self.path or Path.new()
        self.path:show(root,player:GetAttribute("ReducedEffects")==true,os.clock())
    elseif self.path then self.path:hide() end
end

return Tutorial
