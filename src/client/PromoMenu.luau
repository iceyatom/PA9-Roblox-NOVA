local player=game.Players.LocalPlayer
local Gui=game:GetService("GuiService")
local Core=game:GetService("StarterGui")
local UIS=game:GetService("UserInputService")
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local Reveal=require(script.Parent.ShopReveal)
local MobilePanel=require(script.Parent.MobilePanel)
local C=W.colors
local Menu={}
Menu.__index=Menu
local width=560
local function label(parent,name,x,y,w,h,value,size,color)
    return W.text(parent,name,x,y,w,h,value,size,color,Enum.Font.GothamBold)
end
local function button(parent,name,x,y,w,value,primary,fn)
    local b=Style.button(parent,name,x,y,w,46,value,primary)
    b.Activated:Connect(fn)
    return b
end
local function field(parent,name,x,y,w,value,size)
    local box=Instance.new("TextBox")
    box.Name=name;box.Position=UDim2.fromOffset(x,y);box.Size=UDim2.fromOffset(w,54)
    box.Text=value;box.Font=Enum.Font.GothamBold;box.TextSize=size or 22
    box.TextColor3=C.white;box.PlaceholderColor3=C.muted;box.BackgroundColor3=C.ink
    box.ClearTextOnFocus=false;box.ZIndex=3;box.ClipsDescendants=true
    Style.surface(box,8);box.Parent=parent
    box.Focused:Connect(function() box.CursorPosition=#box.Text+1;box.SelectionStart=1 end)
    return box
end
local function rewardName(p)
    return p.reward=="shards" and "Shards" or (p.amount==1 and "Stream Crate" or "Stream Crates")
end
local function starter()
    return {id=0,amount=5,minutes=30,limit=25,reward="crate_stream"}
end
function Menu.new(parent,clear,settings,inventory)
    local self=setmetatable({available=true,opened=false,clear=clear,inventory=inventory,presets={},index=1,epoch=0},Menu)
    local gui=Instance.new("ScreenGui")
    gui.Name="NOVACodes";gui.DisplayOrder=5;gui.ResetOnSpawn=false
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=parent;self.gui=gui
    local launcher=W.button(gui,"CodesButton",0,0,220,72,"Codes",false)
    launcher.Font=Enum.Font.GothamBlack;launcher.BackgroundColor3=C.panel;launcher.TextSize=26
    Style.surface(launcher,10);self.launcher=launcher
    local function position()
        -- MobileLobby scales the full-size button, even if Settings starts compact.
        if not UIS.TouchEnabled and launcher.Parent==gui then
            -- On short desktops Collections occupies the right column below Settings.
            -- Keep Codes beside Inventory, above the compact boost timers.
            local size=gui.AbsoluteSize
            if size.Y<504 and settings.Position.X.Offset==-16 then
                local w=math.clamp(size.X-488,68,220)
                launcher.AnchorPoint=Vector2.new(.5,0)
                launcher.Position=UDim2.new(.5,0,0,96)
                launcher.Size=UDim2.fromOffset(w,72);launcher.TextSize=w<120 and 16 or 24
                return
            end
            launcher.AnchorPoint=settings.AnchorPoint
            launcher.Position=settings.Position+UDim2.fromOffset(0,80)
            launcher.Size=settings.Size;launcher.TextSize=settings.TextSize
        end
    end
    for _,prop in {"Position","Size","TextSize"} do settings:GetPropertyChangedSignal(prop):Connect(position) end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(position)
    position()
    local overlay=Instance.new("ScrollingFrame")
    overlay.Name="Overlay";overlay.Size=UDim2.fromScale(1,1);overlay.Visible=false;overlay.Active=true
    overlay.BorderSizePixel=0;overlay.BackgroundColor3=C.ink;overlay.BackgroundTransparency=.18
    overlay.ScrollBarThickness=4;overlay.ScrollBarImageColor3=C.purple;overlay.ScrollingDirection=Enum.ScrollingDirection.Y
    overlay.ZIndex=20;overlay.Parent=gui;self.overlay=overlay
    self.panel=W.box(overlay,"Panel",0,0,width,340,C.panel)
    Style.surface(self.panel,16)
    self.scale=Instance.new("UIScale");self.scale.Parent=self.panel
    self.panel.AnchorPoint=Vector2.new(.5,0)
    local layer=W.box(gui,"CodeCelebration",0,0,0,0,C.ink,40)
    layer.Size=UDim2.fromScale(1,1);layer.BackgroundTransparency=.08
    layer.Active=true;layer.Visible=false;self.revealLayer=layer
    local panel=W.box(layer,"Panel",0,0,1040,650,C.ink)
    panel.ClipsDescendants=true;Style.surface(panel,12)
    MobilePanel.attach(layer,panel)
    self.reveal=Reveal.new(panel,function() self:finishReveal() end,function(crateId)
        self:setOpen(false)
        self.inventory:showCrates(crateId)
    end)
    gui.Destroying:Once(function() self.reveal:hide() end)
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:layout() end)
    launcher.Activated:Connect(function() if not self.reveal.active then self:setOpen(not self.opened) end end)
    UIS.InputBegan:Connect(function(input)
        if not self.opened or input.KeyCode~=Enum.KeyCode.ButtonB or UIS:GetFocusedTextBox() then return end
        if self.reveal.active then
            if self.reveal.overlay.Continue.Visible then self:finishReveal() end
        else self:setOpen(false) end
    end)
    Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function()
        if not self.reveal.active or not Gui.SelectedObject then return end
        if not Gui.SelectedObject:IsDescendantOf(panel) then
            local done=self.reveal.overlay and self.reveal.overlay:FindFirstChild("Continue")
            Gui.SelectedObject=done and done.Visible and done or nil
        end
    end)
    player:GetAttributeChangedSignal("CanManageCodes"):Connect(function()
        if self.opened then self:draw() end
    end)
    task.spawn(function()
        while gui.Parent do
            task.wait(.5)
            if self.opened and self.admin and self.live then
                self:tick()
                if self.live and not self.busy and not self.confirm and not UIS:GetFocusedTextBox() and os.clock()>=self.nextPoll then
                    self:invoke("list",nil,true)
                end
            end
        end
    end)
    return self
end
function Menu:showReceipt(receipt)
    local size=self.gui.AbsoluteSize
    local compact=size.X<1000 or size.Y<560
    local w=compact and math.clamp(size.X-28,460,720) or 1040
    local h=not UIS.TouchEnabled and size.Y<560 and math.max(300,size.Y-24) or 650
    self.reveal.panel.Size=UDim2.fromOffset(w,h)
    self.overlay.Visible=false;self.revealLayer.Visible=true
    self.reveal:showCode(receipt)
end
function Menu:finishReveal()
    self.reveal:hide();self.revealLayer.Visible=false
    self.overlay.Visible=self.opened
    if self.opened and UIS:GetLastInputType().Name:match("Gamepad") then Gui.SelectedObject=self.panel.Code end
end
function Menu:layout()
    local size=self.overlay.AbsoluteSize
    local k=math.min(1,(size.X-20)/width,math.max(.79,(size.Y-28)/self.panel.Size.Y.Offset))
    self.scale.Scale=math.max(.1,k)
    local h=self.panel.Size.Y.Offset*self.scale.Scale
    self.panel.Position=UDim2.new(.5,0,0,math.max(12,(size.Y-h)/2))
    self.overlay.CanvasSize=UDim2.fromOffset(0,h+24)
end
function Menu:setAvailable(value)
    if not value then self:setOpen(false) end
    self.available=value
    self.gui.Enabled=value
end
function Menu:setOpen(value)
    if self.opened==value then return end
    if value and (not self.available or Gui.MenuIsOpen or self.beforeOpen and not self.beforeOpen()) then return end
    self.clear()
    self.opened=value;self.overlay.Visible=value;self.gui:SetAttribute("MenuOpen",value)
    self.epoch+=1;self.busy=false
    if value then
        local module=player.PlayerScripts:FindFirstChild("PlayerModule")
        if module and not self.controls then
            local ok,controls=pcall(function() return require(module):GetControls() end)
            if ok then self.controls=controls end
        end
        if self.controls then self.controls:Disable() end
        self.listEnabled=Core:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
        Core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        self.admin=false;self.message="";self.reward=nil;self.confirm=nil
        self:draw()
    else
        self.reveal:hide();self.revealLayer.Visible=false
        local box=UIS:GetFocusedTextBox()
        if box and box:IsDescendantOf(self.gui) then box:ReleaseFocus() end
        if self.controls then self.controls:Enable() end
        Core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,self.listEnabled)
        if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(self.gui) then Gui.SelectedObject=nil end
    end
end
function Menu:invoke(action,input,quiet)
    if self.busy or not self.opened or self.reveal.active then return end
    self.busy=true
    local epoch=self.epoch
    if not quiet then self.status.Text="Please wait…";self.status.TextColor3=C.muted end
    local ok,result=pcall(function() return game.ReplicatedStorage.NOVA.StreamCodes:InvokeServer(action,input) end)
    if epoch~=self.epoch then return end
    self.busy=false;self.nextPoll=os.clock()+6
    if not ok or type(result)~="table" then result={ok=false,message="Could not connect. Please retry."} end
    if not quiet or not result.ok then
        self.message=result.message or "";self.failed=not result.ok
        self.status.Text=self.message;self.status.TextColor3=self.failed and C.red or C.mint
    end
    if not result.ok then return end
    self.confirm=nil
    if action=="redeem" then
        self.reward=result.reward;self:draw()
        if result.receipt then self:showReceipt(result.receipt) end
        return
    end
    local old=self.presets[self.index]
    local id=result.id or old and old.id
    self.presets=result.presets;self.offset=result.now-os.clock()
    self.index=1
    for i,p in self.presets do if p.id==id then self.index=i end end
    self.admin=true
    local current=self.presets[self.index]
    if quiet and self.live and current and current.run and current.run.code==self.live.code then
        self.live=current.run;self:tick();return
    end
    if quiet then self.message="Code ended. The preset is ready to reuse." end
    self:draw()
end
function Menu:tick()
    local r=self.live
    local left=math.max(0,math.ceil(r.ends-(os.clock()+self.offset)))
    self.timer.Text=("%s   •   %02d:%02d:%02d"):format(r.paused and "PAUSED" or "LIVE",math.floor(left/3600),math.floor(left/60)%60,left%60)
    self.timer.TextColor3=r.paused and W.rgb("ffbd62") or C.mint
    local limit=r.limit
    self.count.Text=("%d / %d claimed"):format(r.count,limit)
    self.bar.Size=UDim2.fromScale(r.count/limit,1)
    if left==0 then
        self.confirm=nil
        self.presets[self.index].run=nil
        self.failed=false
        self.message="Code expired. The preset is ready to reuse."
        self:draw()
    end
end
function Menu:draw()
    local panel=self.panel
    for _,obj in panel:GetChildren() do if obj:IsA("GuiObject") then obj:Destroy() end end
    self.live=nil;self.overlay.CanvasPosition=Vector2.zero
    local admin=self.admin
    local height=admin and 520 or 326
    panel.Size=UDim2.fromOffset(width,height);self:layout()
    local title=label(panel,"Title",26,18,320,48,admin and "Stream codes" or "Redeem a code",29,C.white)
    title.Font=Enum.Font.GothamBlack
    button(panel,"Close",488,18,46,"×",false,function() self:setOpen(false) end)
    if player:GetAttribute("CanManageCodes") then
        button(panel,"Switch",350,18,126,admin and "Redeem" or "Manage",false,function()
            if self.busy then return end
            if admin then self.admin=false;self.confirm=nil;self.message="";self:draw()
            else self:invoke("list") end
        end)
    end
    self.status=label(panel,"Status",26,height-64,508,52,self.message,16,self.failed and C.red or C.mint)
    self.status.TextWrapped=true;self.status.TextTruncate=Enum.TextTruncate.None
    self.status.TextXAlignment=Enum.TextXAlignment.Center
    if not admin then
        label(panel,"Hint",26,83,508,28,"Enter your stream code to claim a reward.",18,C.muted)
        local box=field(panel,"Code",26,124,508,"",26)
        box.PlaceholderText="Enter code"
        local function submit() self:invoke("redeem",box.Text) end
        box.FocusLost:Connect(function(enter) if enter then submit() end end)
        local crates=self.reward=="crate_stream"
        button(panel,"Redeem",26,198,crates and 245 or 508,"Redeem",true,submit)
        if crates then
            button(panel,"View",283,198,251,"View Stream Crates",false,function()
                self:setOpen(false);self.inventory:showCrates("crate_stream")
            end)
        end
        if UIS:GetLastInputType().Name:match("Gamepad") then Gui.SelectedObject=box end
        return
    end
    local p=self.presets[self.index] or starter()
    local function navigate(index)
        if self.busy then return end
        self.index=index;self.message="";self.confirm=nil;self:draw()
    end
    local n=#self.presets
    button(panel,"Prev",26,86,48,"‹",false,function() navigate(self.index>1 and self.index-1 or math.max(n,1)) end)
    local heading=label(panel,"Preset",80,86,194,46,p.id==0 and "New preset" or ("Preset %d of %d"):format(self.index,n),19,C.white)
    heading.TextXAlignment=Enum.TextXAlignment.Center
    button(panel,"Next",280,86,48,"›",false,function() navigate(self.index<n and self.index+1 or 1) end)
    button(panel,"New",340,86,194,"+  New preset",false,function() navigate(n+1) end)
    local function confirm(action,btn)
        if self.busy then return end
        if self.confirm==action then
            self:invoke(action,{id=p.id,code=p.run and p.run.code})
        else
            self.confirm=action;btn.Text="Confirm";btn.BackgroundColor3=C.red
            task.delay(4,function()
                if btn.Parent and self.confirm==action then self.confirm=nil;btn.Text=action=="end" and "End code" or "Delete";btn.BackgroundColor3=C.line end
            end)
        end
    end
    if not p.run then
        label(panel,"Reward",26,151,508,28,"REWARD",15,C.muted)
        local reward=p.reward
        local choices={}
        local function choose(key)
            reward=key
            for id,b in choices do b.BackgroundColor3=id==key and C.purple or C.line end
        end
        for i,key in {"crate_stream","shards"} do
            choices[key]=button(panel,key,26+(i-1)*260,185,248,i==1 and "Stream Crates" or "Shards",false,function() choose(key) end)
        end
        choose(reward)
        local fields={}
        for i,entry in {{"amount","Quantity"},{"limit","Players"},{"minutes","Minutes"}} do
            local x=26+(i-1)*174
            label(panel,entry[1].."Label",x,251,160,28,entry[2],18,C.muted)
            fields[entry[1]]=field(panel,entry[1],x,283,160,tostring(p[entry[1]]))
        end
        label(panel,"Limits",26,343,508,30,"Up to 100 crates or 10,000 Shards  •  500 players  •  7 days",16,C.muted)
        local function save(action)
            local data={id=p.id,reward=reward}
            for name,box in fields do data[name]=tonumber(box.Text) end
            self:invoke(action,data)
        end
        if p.id~=0 then
            local del
            del=button(panel,"Delete",26,396,106,"Delete",false,function() confirm("delete",del) end)
        end
        button(panel,"Save",p.id==0 and 26 or 144,396,p.id==0 and 230 or 112,"Save",false,function() save("save") end)
        button(panel,"Launch",268,396,266,"Generate & activate",true,function() save("launch") end)
        return
    end
    local r=p.run
    self.live=r
    local card=W.box(panel,"Live",26,154,508,155,C.ink);Style.surface(card,10)
    self.timer=label(card,"Countdown",16,9,250,28,"",17,C.mint)
    self.count=label(card,"Claims",268,9,224,28,"",17,C.white)
    self.count.TextXAlignment=Enum.TextXAlignment.Right
    local track=W.box(card,"Track",16,44,476,5,C.line)
    self.bar=W.box(track,"Progress",0,0,0,5,C.mint)
    local code=field(card,"GeneratedCode",16,62,245,r.code,30);code.TextEditable=false
    local summary=label(card,"Summary",276,58,220,66,("%d × %s"):format(p.amount,rewardName(p)),19,C.white)
    summary.TextWrapped=true
    label(card,"Hint",16,120,480,28,"One redemption per account across all servers",15,C.muted)
    local minutes=field(panel,"ExtendBy",26,323,82,"15")
    local limit=field(panel,"PlayerCap",286,323,90,tostring(r.limit))
    local function change(action)
        self:invoke(action,{id=p.id,code=r.code,minutes=tonumber(minutes.Text),limit=tonumber(limit.Text)})
    end
    button(panel,"Extend",117,327,156,"Add minutes",false,function() change("extend") end)
    button(panel,"Limit",386,327,148,"Set limit",false,function() change("limit") end)
    button(panel,"Pause",26,396,248,r.paused and "Resume claims" or "Pause claims",true,function() change(r.paused and "resume" or "pause") end)
    local finish
    finish=button(panel,"End",286,396,248,"End code",false,function() confirm("end",finish) end)
    self:tick()
end
return Menu
