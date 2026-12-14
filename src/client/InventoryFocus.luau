local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local Preview=require(script.Parent.InventoryPreview)
local SetPreview=require(script.Parent.InventorySetPreview)
local Batch=require(script.Parent.BatchOneVisuals)
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local Catalog=require(game.ReplicatedStorage.NOVA.InventoryCatalog)
local Unlock=require(game.ReplicatedStorage.NOVA.UnlockInfo)
local panelWidth,panelHeight=680,636
local Focus={}
Focus.__index=Focus
function Focus.new(gui,onClose)
    return setmetatable({gui=gui,onClose=onClose},Focus)
end
-- An Active frame does not stop clicks on buttons it covers, so everything behind the preview is
-- switched off while it is open. Only what was on before is switched back on.
function Focus:coverSiblings()
    self.covered={}
    for _,object in self.gui:GetChildren() do
        if object:IsA("GuiObject") and object~=self.root and object.Interactable then
            object.Interactable=false;table.insert(self.covered,object)
        end
    end
end
function Focus:hide()
    for _,object in self.covered or {} do object.Interactable=true end
    self.covered=nil
    self.setView=nil
    if self.connection then self.connection:Disconnect(); self.connection=nil end
    if self.sizeConnection then self.sizeConnection:Disconnect(); self.sizeConnection=nil end
    if self.root then
        local root=self.root; self.root=nil
        Preview.stopSounds(root); root:Destroy()
    end
end
function Focus:showSet(item,data,ready,onEquip)
    self:hide()
    local root=W.box(self.gui,"FocusedPreview",0,0,0,0,W.colors.ink,60)
    root.Size=UDim2.fromScale(1,1); root.BackgroundTransparency=.08; root.Active=true
    self.root=root;self:coverSiblings()
    self.setView=SetPreview.new(root,item,function() self:hide(); self.onClose() end,onEquip)
    self:updateSet(data,ready,false)
    if game:GetService("UserInputService"):GetLastInputType().Name:sub(1,7)=="Gamepad" then
        Gui.SelectedObject=root.Panel.ClosePreview
    end
end
function Focus:updateSet(data,ready,busy,message)
    if self.setView then self.setView:update(data,ready,busy,message) end
end
function Focus:show(item,equipped,owned)
    self:hide()
    local root=W.box(self.gui,"FocusedPreview",0,0,0,0,W.colors.ink,60)
    root.Size=UDim2.fromScale(1,1); root.BackgroundTransparency=.08; root.Active=true
    self.root=root;self:coverSiblings()
    local panel=W.box(root,"Panel",0,0,panelWidth,panelHeight,W.colors.panel)
    panel.AnchorPoint=Vector2.new(.5,.5); panel.Position=UDim2.fromScale(.5,.5)
    Style.surface(panel,12)
    local scale=Instance.new("UIScale"); scale.Parent=panel
    local function resize() scale.Scale=math.min(1.2,(root.AbsoluteSize.X-24)/panelWidth,(root.AbsoluteSize.Y-24)/panelHeight) end
    self.sizeConnection=root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize); resize()
    local name=W.text(panel,"Name",24,20,536,40,item.name,28,W.colors.white,Enum.Font.GothamBold)
    name.TextScaled=true
    local limit=Instance.new("UITextSizeConstraint"); limit.MaxTextSize=28; limit.MinTextSize=14; limit.Parent=name
    local details=W.text(panel,"Ownership",24,62,620,62,(owned and "Unlocked" or "Locked").."\n"..item.rarity..(item.setName and "\n"..item.setName or ""),16,W.colors.muted)
    details.TextYAlignment=Enum.TextYAlignment.Top
    details.TextTruncate=Enum.TextTruncate.None
    local trailPreview=item.category=="tracers"
    if not trailPreview then Preview.icon(panel,item,24,128,224) end
    local context=W.box(panel,"Context",trailPreview and 24 or 264,128,trailPreview and 632 or 392,224,W.colors.ink)
    context.ClipsDescendants=true
    Style.round(context,10)
    if trailPreview and (item.length or 0)==0 then Preview.icon(context,item,216,12,200)
    else Preview.draw(context,item,equipped,true) end
    local description=W.text(panel,"Description",24,356,632,88,item.description,19,W.colors.white)
    description.TextWrapped=true; description.TextTruncate=Enum.TextTruncate.None
    local unlock=W.box(panel,"HowToUnlock",24,450,632,94,W.colors.ink);Style.surface(unlock,10)
    W.text(unlock,"Label",16,8,600,22,"HOW TO UNLOCK",15,W.colors.mint,Enum.Font.GothamBold)
    local hint=W.text(unlock,"Hint",16,32,600,54,Unlock.hint(Catalog,item),17,W.colors.white,Enum.Font.GothamBold)
    hint.TextWrapped=true;hint.TextTruncate=Enum.TextTruncate.None;hint.TextYAlignment=Enum.TextYAlignment.Top
    if item.category=="sounds" then
        local audition=Style.button(panel,"Audition",24,562,400,48,"Play sound",true)
        audition.Activated:Connect(function() Preview.sound(root,item) end)
    end
    local close=Style.button(panel,"ClosePreview",448,562,208,48,"Back",false)
    close.Activated:Connect(function() self:hide(); self.onClose() end)
    if game:GetService("UserInputService"):GetLastInputType().Name:sub(1,7)=="Gamepad" then Gui.SelectedObject=close end
    if trailPreview and Batch.tracerMode(item)=="sprite" then
        self.connection=Run.RenderStepped:Connect(function()
            if Batch.reduced() then return end
            local tracer=context:FindFirstChild("TracerPreview")
            local art=tracer and tracer:FindFirstChild("BatchArt")
            if art then Batch.apply(art,item,"wakes",math.floor(os.clock()*18)%item.frames) end
        end)
    end
end
return Focus
