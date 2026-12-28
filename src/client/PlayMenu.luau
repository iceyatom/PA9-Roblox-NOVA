local CAS=game:GetService("ContextActionService")
local Gui=game:GetService("GuiService")
local Tween=game:GetService("TweenService")
local Input=game:GetService("UserInputService")
local W=require(script.Parent.Widgets)
local C=W.colors
local Menu={}
Menu.__index=Menu

local modes=require(game.ReplicatedStorage.NOVA.PlayModes)
local moveIn=TweenInfo.new(.2,Enum.EasingStyle.Quart,Enum.EasingDirection.Out)
local pressIn=TweenInfo.new(.09,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)

local function corner(object,radius)
    local round=Instance.new("UICorner")
    round.CornerRadius=UDim.new(0,radius)
    round.Parent=object
end

local function gradient(object,rotation,colors,transparency)
    local fade=Instance.new("UIGradient")
    fade.Rotation=rotation
    fade.Color=colors
    if transparency then fade.Transparency=transparency end
    fade.Parent=object
    return fade
end

local function modeCard(self,mode)
    local button=W.button(self.panel,mode.id,0,0,0,0,"",false)
    button.AnchorPoint=Vector2.new(.5,.5)
    button.BackgroundColor3=C.ink
    button.AutoButtonColor=false
    button.ClipsDescendants=true
    corner(button,13)
    W.stroke(button,mode.color:Lerp(C.ink,.50),1.5)
    local border=button:FindFirstChildOfClass("UIStroke")
    local scale=Instance.new("UIScale")
    scale.Parent=button

    local art=W.box(button,"Art",0,0,0,0,mode.color:Lerp(C.ink,.64))
    art.Size=UDim2.fromScale(1,1)
    corner(art,13)
    gradient(art,48,ColorSequence.new(mode.color:Lerp(C.ink,.32),C.ink))
    local image=Instance.new("ImageLabel")
    image.Name="Artwork"
    image.Size=UDim2.fromScale(1,1)
    image.BackgroundTransparency=1
    image.ScaleType=Enum.ScaleType.Crop
    image.Image=mode.image
    image.ZIndex=2
    corner(image,13)
    image.Parent=button
    local shade=W.box(button,"Shade",0,0,0,0,C.ink,3)
    shade.Size=UDim2.fromScale(1,1)
    corner(shade,13)
    gradient(shade,90,ColorSequence.new(Color3.new(1,1,1)),NumberSequence.new({
        NumberSequenceKeypoint.new(0,.9),
        NumberSequenceKeypoint.new(.49,.87),
        NumberSequenceKeypoint.new(.77,.20),
        NumberSequenceKeypoint.new(1,0),
    }))
    local title=W.text(button,"Title",17,0,0,33,mode.title,24,C.white,Enum.Font.GothamBlack)
    title.Position=UDim2.new(0,17,1,-67)
    title.Size=UDim2.new(1,-32,0,33)
    title.ZIndex=4
    local detail=W.text(button,"Detail",18,0,0,22,mode.detail,14,C.muted,Enum.Font.GothamMedium)
    detail.Position=UDim2.new(0,18,1,-35)
    detail.Size=UDim2.new(1,-43,0,22)
    detail.ZIndex=4
    local arrow=W.text(button,"Arrow",0,0,18,22,"›",25,mode.color,Enum.Font.GothamBold)
    arrow.Position=UDim2.new(1,-24,1,-37)
    arrow.ZIndex=4

    local layoutBanner
    if mode.id=="tournament" then
        detail.TextColor3=C.white
        layoutBanner=require(script.Parent.TournamentArt).banner(button,image,shade)
    end
    local hover,down,clicked=false,false,false
    local scaleTween,edgeTween
    local function animate()
        if scaleTween then scaleTween:Cancel() end
        if edgeTween then edgeTween:Cancel() end
        local focused=hover or Gui.SelectedObject==button
        local pressed=down or clicked
        local size=pressed and .967 or focused and 1.038 or 1
        local color=focused and mode.color or mode.color:Lerp(C.ink,.50)
        local weight=focused and 3 or 1.5
        if self.player:GetAttribute("ReducedEffects") then
            scale.Scale=1
            border.Color,border.Thickness=color,weight
            return
        end
        local timing=pressed and pressIn or moveIn
        scaleTween=Tween:Create(scale,timing,{Scale=size})
        edgeTween=Tween:Create(border,timing,{Color=color,Thickness=weight})
        scaleTween:Play()
        edgeTween:Play()
    end
    button.MouseEnter:Connect(function()
        hover=Input.PreferredInput==Enum.PreferredInput.KeyboardAndMouse
        animate()
    end)
    button.MouseLeave:Connect(function() hover,down=false,false; animate() end)
    button.MouseButton1Down:Connect(function() down=true; animate() end)
    button.MouseButton1Up:Connect(function() down=false; animate() end)
    button.SelectionGained:Connect(animate)
    button.SelectionLost:Connect(animate)
    button.Activated:Connect(function()
        if self.pending or not self.gui:GetAttribute("MenuOpen") then return end
        clicked=true
        animate()
        self:select(mode.id)
        clicked=false
        animate()
    end)
    self.overlay:GetPropertyChangedSignal("Visible"):Connect(function()
        if not self.overlay.Visible then hover,down,clicked=false,false,false; animate() end
    end)
    return {button=button,title=title,layoutBanner=layoutBanner}
end

function Menu:layout()
    local viewport=self.gui.AbsoluteSize
    local portrait=viewport.X<600 and viewport.X<viewport.Y
    local short=not portrait and viewport.Y<420
    local width,height=portrait and 368 or 868,portrait and 594 or short and 406 or 516
    self.canvas.Size=UDim2.fromOffset(width,height)
    self.fit.Scale=math.clamp(math.min((viewport.X-24)/width,(viewport.Y-24)/height),.01,1.22)
    self.dockScale.Scale=math.clamp(math.min(viewport.X/650,viewport.Y/300),.01,1)
    for i,card in self.cards do
        local button=card.button
        local central=i==2
        if card.layoutBanner then
            card.layoutBanner(portrait)
            button.Size=UDim2.fromOffset(portrait and 332 or 816,112)
            button.Position=UDim2.fromOffset(width/2,height-92)
            button.NextSelectionUp=self.cards[portrait and 3 or 2].button
        elseif portrait then
            button.Size=UDim2.fromOffset(332,112)
            button.Position=UDim2.fromOffset(184,129+(i-1)*124)
            card.title.TextSize=22
            button.NextSelectionLeft=nil
            button.NextSelectionRight=nil
            button.NextSelectionUp=i==1 and self.close or self.cards[i-1].button
            button.NextSelectionDown=self.cards[i+1].button
        else
            button.Size=UDim2.fromOffset(central and 276 or 244,(central and 276 or 252)-(short and 110 or 0))
            button.Position=UDim2.fromOffset(({148,434,720})[i],short and 155 or 210)
            card.title.TextSize=central and 26 or 22
            button.NextSelectionLeft=i>1 and self.cards[i-1].button or nil
            button.NextSelectionRight=i<3 and self.cards[i+1].button or nil
            button.NextSelectionUp=self.close
            button.NextSelectionDown=self.cards[4].button
        end
    end
end

function Menu.new(player,remote)
    local self=setmetatable({player=player,remote=remote,cards={}},Menu)
    local gui=Instance.new("ScreenGui")
    gui.Name="NOVAPlay"
    gui.DisplayOrder=8
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    gui.ResetOnSpawn=false
    gui.Enabled=false
    gui.Parent=player.PlayerGui
    self.gui=gui

    local dock=W.box(gui,"Dock",0,0,344,90)
    dock.AnchorPoint=Vector2.new(.5,1)
    dock.Position=UDim2.new(.5,0,1,-26)
    self.dock=dock
    local dockScale=Instance.new("UIScale")
    dockScale.Parent=dock
    self.dockScale=dockScale
    local shadow=W.box(dock,"Shadow",0,8,344,82,Color3.fromHex("1e0d42"))
    corner(shadow,10)
    local launcher=W.actionButton(dock,"OpenPlay",0,0,344,82,"Play")
    launcher.TextSize=42
    self.launcher=launcher

    local overlay=W.box(gui,"Overlay",0,0,0,0,C.ink,20)
    overlay.Size=UDim2.fromScale(1,1)
    overlay.BackgroundTransparency=.21
    overlay.Active=true
    overlay.Visible=false
    self.overlay=overlay
    local canvas=W.box(overlay,"Canvas",0,0,0,0)
    canvas.AnchorPoint=Vector2.new(.5,.5)
    canvas.Position=UDim2.fromScale(.5,.5)
    self.canvas=canvas
    local fit=Instance.new("UIScale")
    fit.Parent=canvas
    self.fit=fit
    local panel=W.box(canvas,"Panel",0,0,0,0,C.panel)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.5)
    panel.Size=UDim2.fromScale(1,1)
    corner(panel,17)
    W.stroke(panel,C.line,1.5)
    gradient(panel,45,ColorSequence.new(Color3.fromHex("232039"),C.panel))
    self.panel=panel
    local motion=Instance.new("UIScale")
    motion.Parent=panel
    self.motion=motion
    W.text(panel,"Title",23,12,180,47,"Play",34,C.white,Enum.Font.GothamBlack)
    local close=W.button(panel,"Close",0,0,37,35,"×",false)
    close.Position=UDim2.new(1,-54,0,19)
    close.BackgroundColor3=C.ink
    close.TextSize=23
    corner(close,9)
    self.close=close
    local status=W.text(panel,"Status",23,0,0,24,"",15,C.muted,Enum.Font.GothamMedium)
    status.Position=UDim2.new(0,23,1,-31)
    status.Size=UDim2.new(1,-46,0,24)
    self.status=status

    for i,mode in modes do self.cards[i]=modeCard(self,mode) end
    close.NextSelectionDown=self.cards[2].button
    close.Activated:Connect(function() self:setOpen(false) end)
    launcher.Activated:Connect(function() self:setOpen(true) end)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:layout() end)
    player:GetAttributeChangedSignal("LobbyPlayReady"):Connect(function() self:syncAvailability() end)
    self:layout()
    return self
end

function Menu:syncAvailability()
    local available=self.inLobby and self.player:GetAttribute("LobbyPlayReady")==true
    self.gui.Enabled=available==true
    if not available then self:setOpen(false) end
end

function Menu:setAvailable(inLobby)
    self.inLobby=inLobby
    self:syncAvailability()
end

function Menu:setOpen(open)
    if open and (not self.gui.Enabled or Gui.MenuIsOpen or (self.beforeOpen and not self.beforeOpen())) then return end
    if self.overlay.Visible==open then return end
    self.overlay.Visible=open
    self.dock.Visible=not open
    self.pending=nil
    self.status.Text=""
    if self.openTween then self.openTween:Cancel() end
    self.gui:SetAttribute("MenuOpen",open)
    if open then
        self.motion.Scale=1
        if self.player:GetAttribute("ReducedEffects")~=true then
            self.motion.Scale=.95
            self.openTween=Tween:Create(self.motion,moveIn,{Scale=1})
            self.openTween:Play()
        end
        CAS:BindActionAtPriority("NOVA_PlayMenuBack",function(_,state)
            if state==Enum.UserInputState.Begin then self:setOpen(false) end
            return Enum.ContextActionResult.Sink
        end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.Escape,Enum.KeyCode.ButtonB)
        if Input.PreferredInput==Enum.PreferredInput.Gamepad then Gui.SelectedObject=self.cards[2].button end
    else
        CAS:UnbindAction("NOVA_PlayMenuBack")
        if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(self.overlay) then
            Gui.SelectedObject=self.gui.Enabled and self.launcher or nil
        end
    end
end

function Menu:select(mode)
    self.pending=mode
    if self.player:GetAttribute("ReducedEffects")~=true then task.wait(pressIn.Time) end
    if self.pending~=mode or not self.overlay.Visible then return end
    local ok,accepted=pcall(function() return self.remote:InvokeServer(mode) end)
    if self.pending~=mode then return end
    if ok and accepted then self:setOpen(false);return end
    self.pending=nil
    self.status.Text="Couldn’t start this mode. Try again."
end

return Menu
