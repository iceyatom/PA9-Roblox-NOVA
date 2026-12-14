-- Lobby collection browser: rarity tabs, one row per item set, locked pieces grayed out.
local Players=game:GetService("Players")
local Gui=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Run=game:GetService("RunService")
local Text=game:GetService("TextService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local Catalog=require(shared.InventoryCatalog)
local Inventory=require(shared.Inventory)
local Rows=require(shared.CollectionRows)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local MobilePanel=require(script.Parent.MobilePanel)
local SetPreview=require(script.Parent.InventorySetPreview)
local Focus=require(script.Parent.InventoryFocus)
local C=W.colors
local Menu={};Menu.__index=Menu
-- A shorter panel fills more of a landscape phone, which keeps its text readable.
local width,height=1080,UIS.TouchEnabled and 480 or 700
local pad=24
local inner=width-2*pad
local headings={skins="Skin",bullets="Bullet skin",tracers="Tracer",backgrounds="Background",sounds="Sound effect"}
local listTop,listHeight=178,height-178-16
local rowHeight,rowStep=136,146
local labelWidth=182
local cellGap=8
local cellWidth=math.floor((inner-12-labelWidth-cellGap*#Rows.categories)/#Rows.categories)
local cellHeight=rowHeight-16
local artHeight=78
local function gamepad() return UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" end
local function label(parent,name,x,y,w,h,value,size,color)
    local text=W.text(parent,name,x,y,w,h,value,size,color,Enum.Font.GothamBold)
    text.TextWrapped=true;text.TextTruncate=Enum.TextTruncate.None
    return text
end
-- TextScaled works in screen pixels and cuts names off once the panel is scaled down.
local function fitted(text,max)
    local size=Text:GetTextSize(text.Text,max,text.Font,Vector2.new(10000,100)).X
    text.TextSize=math.min(max,math.floor(max*.94*text.Size.X.Offset/math.max(1,size)))
end
local function cellX(index) return labelWidth+(index-1)*(cellWidth+cellGap) end

function Menu.new(playerGui,clear,beforeOpen,getProfile)
    local self=setmetatable({available=true,opened=false,clear=clear,beforeOpen=beforeOpen,getProfile=getProfile,
        sections=Rows.build(Catalog),tab=1,rows={},total=0},Menu)
    for _,section in self.sections do self.total+=section.total end
    local gui=Instance.new("ScreenGui");gui.Name="NOVACollections";gui.ResetOnSpawn=false;gui.DisplayOrder=5
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=playerGui;self.gui=gui
    self.launcher=W.button(gui,"CollectionsButton",16,496,220,72,"Collections",false)
    self.launcher.BackgroundColor3=C.panel;self.launcher.Font=Enum.Font.GothamBlack;self.launcher.TextSize=26
    Style.surface(self.launcher,10)
    self.launcherScale=Instance.new("UIScale");self.launcherScale.Parent=self.launcher
    local overlay=W.box(gui,"CollectionsOverlay",0,0,0,0,C.ink,20);overlay.Size=UDim2.fromScale(1,1)
    overlay.BackgroundTransparency=.08;overlay.Active=true;overlay.Visible=false;self.overlay=overlay
    self.panel=W.box(overlay,"Panel",0,0,width,height,C.panel);self.panel.Active=true;Style.surface(self.panel,12)
    MobilePanel.attach(overlay,self.panel)
    label(self.panel,"Title",pad,16,380,48,"Collections",36,C.white).Font=Enum.Font.GothamBlack
    self.summary=label(self.panel,"Summary",420,20,width-420-96,40,"",20,C.mint)
    self.summary.TextXAlignment=Enum.TextXAlignment.Right
    self.close=Style.button(self.panel,"Close",width-80,18,56,44,"×",false);self.close.TextSize=28
    self.tabs={}
    local tabWidth=(inner-8*(#self.sections-1))/#self.sections
    for i,section in self.sections do
        local tab=Style.button(self.panel,"Tab_"..section.rarity,pad+(i-1)*(tabWidth+8),78,tabWidth,48,section.rarity,false)
        tab.TextSize=20;tab.TextColor3=W.rgb(Catalog.rarityColors[section.rarity])
        tab.Activated:Connect(function() self:setTab(i) end);self.tabs[i]=tab
    end
    for i,category in Rows.categories do
        local heading=label(self.panel,"Column_"..category,pad+cellX(i),138,cellWidth,32,headings[category],18,C.muted)
        heading.TextXAlignment=Enum.TextXAlignment.Center
    end
    label(self.panel,"Column_Set",pad+14,138,labelWidth-14,32,"Set",18,C.muted)
    local list=Instance.new("ScrollingFrame");list.Name="Rows";list.BackgroundTransparency=1;list.BorderSizePixel=0
    list.Position=UDim2.fromOffset(pad,listTop);list.Size=UDim2.fromOffset(inner,listHeight)
    list.ScrollingDirection=Enum.ScrollingDirection.Y;list.ScrollBarThickness=6;list.ScrollBarImageColor3=C.purple
    list.ClipsDescendants=true;list.Parent=self.panel;self.list=list
    self.focus=Focus.new(gui,function() self:closePreview() end)
    self.launcher.Activated:Connect(function() self:setOpen(not self.opened) end)
    self.close.Activated:Connect(function() self:setOpen(false) end)
    for _,property in {"CanvasPosition","AbsoluteSize"} do
        list:GetPropertyChangedSignal(property):Connect(function() self:syncRows() end)
    end
    Gui.MenuOpened:Connect(function() self:setOpen(false) end)
    Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function()
        local selected,preview=Gui.SelectedObject,self.focus.root
        if not self.opened or not selected then return end
        if preview then
            if not selected:IsDescendantOf(preview) then Gui.SelectedObject=preview:FindFirstChild("ClosePreview",true) end
        elseif not selected:IsDescendantOf(overlay) then Gui.SelectedObject=self.close end
    end)
    CAS:BindActionAtPriority("NOVA_CollectionsClose",function(_,state)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then
            if self.focus.root then self:closePreview() else self:setOpen(false) end
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.Escape,Enum.KeyCode.ButtonB)
    CAS:BindActionAtPriority("NOVA_CollectionsTabs",function(_,state,input)
        if not self.opened then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin and not self.focus.root then
            self:setTab((self.tab-1+(input.KeyCode==Enum.KeyCode.ButtonR1 and 1 or -1))%#self.sections+1)
            Gui.SelectedObject=self.tabs[self.tab]
        end
        return Enum.ContextActionResult.Sink
    end,false,Enum.ContextActionPriority.High.Value+45,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1)
    shared:WaitForChild("InventoryState").OnClientEvent:Connect(function(profile)
        if not self.latest or profile.version>=self.latest.version then self.latest=profile end;self:refresh()
    end)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:placeLauncher() end)
    self:placeLauncher()
    return self
end
function Menu:placeLauncher()
    local size=self.gui.AbsoluteSize
    self.launcherScale.Scale=math.min(1,math.max(.5,(size.X-32)/220))
    self.launcher.Position=size.Y<580 and UDim2.new(1,-236,1,-328) or UDim2.fromOffset(16,496)
end
function Menu:profile()
    local profile=self.getProfile and self.getProfile()
    return profile and (not self.latest or profile.version>self.latest.version) and profile or self.latest or profile
end
function Menu:clearRows()
    for index,row in self.rows do row.root:Destroy();self.rows[index]=nil end
end
function Menu:buildRow(index,source)
    local root=W.box(self.list,"Row"..index,1,1+(index-1)*rowStep,inner-12,rowHeight,C.ink);Style.surface(root,10)
    root:SetAttribute("Set",source.name)
    local name=label(root,"SetName",14,6,labelWidth-24,62,source.name,22,C.white);name.TextYAlignment=Enum.TextYAlignment.Bottom
    local count=label(root,"Count",14,72,labelWidth-24,36,"",16,C.muted);count.TextYAlignment=Enum.TextYAlignment.Top
    local row={root=root,source=source,count=count,cells={}}
    for i,category in Rows.categories do
        local item=source.items[category]
        local cell=item and W.button(root,"Cell_"..category,cellX(i),8,cellWidth,cellHeight,"",false)
            or W.box(root,"Cell_"..category,cellX(i),8,cellWidth,cellHeight)
        Style.surface(cell,8)
        if not item then
            -- An empty slot: the set has no piece of this type.
            cell:FindFirstChildOfClass("UIStroke").Transparency=.5
            continue
        end
        cell:SetAttribute("ItemId",item.id);cell.BackgroundColor3=C.panel
        cell.Activated:Connect(function() self:openPreview(item) end)
        local art=SetPreview.artwork(cell,item,cellWidth-8,artHeight);art.Position=UDim2.fromOffset(4,4)
        local title=label(cell,"ItemName",6,83,cellWidth-12,18,item.name,16,C.white)
        title.TextXAlignment=Enum.TextXAlignment.Center;title.TextWrapped=false;fitted(title,16)
        local state=label(cell,"State",6,100,cellWidth-12,15,"",13,C.muted);state.TextXAlignment=Enum.TextXAlignment.Center
        local accent=W.box(cell,"Rarity",10,cellHeight-4,cellWidth-20,3,W.rgb(Catalog.rarityColors[item.rarity]));Style.round(accent,2)
        table.insert(row.cells,{item=item,root=cell,art=art,title=title,state=state,accent=accent})
    end
    return row
end
function Menu:updateRow(row,data)
    local owned=0
    for _,cell in row.cells do
        local has=Inventory.owns(data,cell.item.id)
        if has then owned+=1 end
        cell.root:SetAttribute("Locked",not has)
        SetPreview.dim(cell.art,has)
        cell.title.TextColor3=has and C.white or C.muted
        cell.state.Text=has and "Owned" or "Locked";cell.state.TextColor3=has and C.mint or C.muted
        cell.accent.BackgroundTransparency=has and 0 or .6
    end
    row.count.Text=row.source.set and ("%d of %d owned"):format(owned,row.source.total) or "Not part of a set"
    row.count.TextColor3=row.source.set and owned==row.source.total and C.mint or C.muted
end
-- Cosmetic artwork is animated, so only rows on or next to the screen exist.
function Menu:syncRows()
    local profile=self:profile();local data=profile and profile.data
    if not self.opened or not data then return end
    local rows=self.sections[self.tab].rows
    -- CanvasPosition is in screen pixels, while rows are laid out before the panel is scaled.
    local y=self.list.CanvasPosition.Y*listHeight/math.max(1,self.list.AbsoluteSize.Y)
    local first=math.max(1,math.floor(y/rowStep))
    local last=math.min(#rows,math.ceil((y+listHeight)/rowStep)+1)
    for index,row in self.rows do
        if index<first or index>last then row.root:Destroy();self.rows[index]=nil end
    end
    for index=first,last do
        if not self.rows[index] then
            local row=self:buildRow(index,rows[index]);self.rows[index]=row
            self:updateRow(row,data)
        end
    end
end
function Menu:openPreview(item)
    local profile=self:profile();local data=profile and profile.data
    if not self.opened or not data then return end
    self.previewed=item.id;self.list.ScrollingEnabled=false
    -- Bullets are shown without the equipped tracer, so the preview holds only this item.
    self.focus:show(item,{tracers=Catalog.defaults.tracers},Inventory.owns(data,item.id))
end
function Menu:closePreview()
    self.focus:hide();self.list.ScrollingEnabled=true
    if not self.opened or not gamepad() then return end
    for _,row in self.rows do
        for _,cell in row.cells do if cell.item.id==self.previewed then Gui.SelectedObject=cell.root;return end end
    end
end
function Menu:setTab(index)
    if self.tab~=index then
        self.tab=index;self:clearRows();self.list.CanvasPosition=Vector2.zero
    end
    self:refresh()
end
function Menu:refresh()
    if not self.opened then return end
    local section=self.sections[self.tab]
    for i,tab in self.tabs do
        local chosen=i==self.tab
        tab.BackgroundColor3=chosen and C.purple or C.line
        tab.TextColor3=chosen and C.white or W.rgb(Catalog.rarityColors[self.sections[i].rarity])
    end
    self.list.CanvasSize=UDim2.fromOffset(0,#section.rows*rowStep)
    local profile=self:profile();local data=profile and profile.data
    if not data then self.summary.Text=profile and profile.status or "Loading collection…";return end
    local all,here=0,0
    for i,entry in self.sections do
        for _,row in entry.rows do
            for _,item in row.items do
                if Inventory.owns(data,item.id) then all+=1;if i==self.tab then here+=1 end end
            end
        end
    end
    self.summary.Text=("%s: %d of %d  ·  All items: %d of %d"):format(section.rarity,here,section.total,all,self.total)
    self:syncRows()
    for _,row in self.rows do self:updateRow(row,data) end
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
        self.list.CanvasPosition=Vector2.zero
        self.playerListWasEnabled=core:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList);core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        if self.controls then self.controls:Disable() end
        CAS:BindActionAtPriority("NOVA_CollectionsMovement",function() return Enum.ContextActionResult.Sink end,false,
            Enum.ContextActionPriority.High.Value+35,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
            Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D)
        Run:BindToRenderStep("NOVA_CollectionsMovement",Enum.RenderPriority.Last.Value+1,function()
            local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid");if humanoid then humanoid:Move(Vector3.zero,false);humanoid.Jump=false end
        end)
        self:refresh()
    else
        self:closePreview();self:clearRows()
        CAS:UnbindAction("NOVA_CollectionsMovement");Run:UnbindFromRenderStep("NOVA_CollectionsMovement")
        if self.controls then self.controls:Enable() end
        if self.playerListWasEnabled~=nil then core:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,self.playerListWasEnabled) end
    end
    Gui.SelectedObject=gamepad() and (open and self.tabs[self.tab] or self.available and self.launcher) or nil
end
return Menu
