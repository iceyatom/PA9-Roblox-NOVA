local shared=game.ReplicatedStorage.NOVA
local Catalog=require(shared.InventoryCatalog)
local Inventory=require(shared.Inventory)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local Preview=require(script.Parent.InventoryPreview)
local Batch=require(script.Parent.BatchOneVisuals)

local C=W.colors
local SetPreview={}
SetPreview.__index=SetPreview
local width,height=680,690
local cardWidth,cardHeight=310,159
local artWidth,artHeight=cardWidth-12,98
local strideX,strideY=322,169
local types={skins="Skin",bullets="Bullet skin",tracers="Tracer",backgrounds="Background",sounds="Sound effect",crates="Crate",tokens="Boost token"}

local function text(parent,name,x,y,w,h,value,size,color)
    local label=W.text(parent,name,x,y,w,h,value,size,color,Enum.Font.GothamBold)
    label.TextWrapped=true
    label.TextTruncate=Enum.TextTruncate.None
    label.TextXAlignment=Enum.TextXAlignment.Center
    return label
end

local function blankBackground(parent,item)
    local image=Batch.overlay(parent,item,"card")
    local crop=image and image.ImageRectSize
    local ratio=crop and crop.X>0 and crop.Y>0 and crop.X/crop.Y or 2
    local w=math.min(artWidth,artHeight*ratio)
    local artwork=image or W.box(parent,"Background",0,0,0,0,Preview.color(item))
    artwork.AnchorPoint=Vector2.new(.5,.5)
    artwork.Position=UDim2.fromScale(.5,.5)
    artwork.Size=UDim2.fromOffset(w,w/ratio)
    artwork.ClipsDescendants=true
    if image then image.ScaleType=Enum.ScaleType.Fit end
end

local function unlockHint(item)
    if item.dailyExclusive then return "Log in on 30 days in Season One, then claim Event Horizon in Daily check-in." end
    if item.prestigePack then return item.description end
    if item.tokenKind then return "Earn this token through Daily check-in, crates, or quests." end
    if item.category=="crates" then return "Earn crates through duels, Daily check-in, or quests." end
    for _,crate in Catalog.items do
        if crate.rewards then
            for _,reward in crate.rewards do
                if reward.id==item.id then return "Find this item in the "..crate.name.."." end
            end
        end
    end
    return "This item has no active unlock source."
end

function SetPreview.new(root,item,onClose,onEquip)
    local self=setmetatable({root=root,item=item,cards={},selected=item.id},SetPreview)
    local panel=W.box(root,"Panel",0,0,width,height,C.panel)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.5)
    Style.surface(panel,12)
    local scale=Instance.new("UIScale");scale.Parent=panel
    local function resize()
        local size=root.AbsoluteSize
        scale.Scale=math.max(.01,math.min(1.25,(size.X-20)/width,(size.Y-20)/height))
    end
    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()

    text(panel,"SetTitle",24,16,632,47,item.collectionName or item.setName,38,C.white)
    self.count=text(panel,"OwnershipCount",24,68,632,29,"",20,C.mint)
    local grid=Instance.new("ScrollingFrame")
    grid.Name="SetPieces"
    grid.BackgroundTransparency=1
    grid.BorderSizePixel=0
    grid.Position=UDim2.fromOffset(24,110)
    grid.Size=UDim2.fromOffset(642,338)
    grid.ScrollingDirection=Enum.ScrollingDirection.Y
    grid.ScrollBarThickness=5
    grid.ScrollBarImageColor3=C.purple
    grid.ClipsDescendants=true
    grid.Parent=panel

    local members=Catalog.setItems(item)
    grid.CanvasSize=UDim2.fromOffset(0,math.ceil(#members/2)*strideY)
    for i,piece in members do
        local card=Style.button(grid,piece.id,(i-1)%2*strideX,math.floor((i-1)/2)*strideY,cardWidth,cardHeight,"",false)
        card:SetAttribute("ItemId",piece.id)
        local art=Instance.new("CanvasGroup")
        art.Name="Artwork"
        art.Size=UDim2.fromOffset(artWidth,artHeight)
        art.Position=UDim2.fromOffset(6,3)
        art.BackgroundTransparency=1
        art.Parent=card
        local preview=W.box(art,"Preview",0,0,artWidth,artHeight)
        if piece.category=="backgrounds" then
            blankBackground(preview,piece)
        elseif piece.category=="bullets" or piece.category=="tracers" then
            Preview.draw(preview,piece,{tracers=Catalog.defaults.tracers},true)
        else
            local size=piece.category=="skins" and 80 or 70
            Preview.icon(preview,piece,(artWidth-size)/2,(artHeight-size)/2,size)
        end
        local name=text(card,"ItemName",6,103,artWidth,29,piece.name,20,C.white)
        name.TextScaled=true
        local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=12;limit.MaxTextSize=20;limit.Parent=name
        local state=text(card,"State",6,134,artWidth,22,"",16,C.muted)
        local entry={item=piece,card=card,art=art,name=name,state=state}
        table.insert(self.cards,entry)
        card.Activated:Connect(function()
            self.selected=piece.id
            if entry.owned and piece.category=="sounds" then Preview.sound(root,piece) end
            self:update(self.data,self.ready,self.busy,self.message)
        end)
    end

    local info=W.box(panel,"PieceInfo",24,461,632,98,C.ink)
    Style.round(info,8)
    self.infoName=text(info,"Name",12,6,608,29,"",21,C.white)
    self.hint=text(info,"Hint",15,38,602,53,"",18,C.muted)
    self.hint:SetAttribute("UnlockHint",false)
    self.status=text(panel,"Status",24,565,632,39,"",18,C.mint)
    self.equip=Style.button(panel,"EquipAll",24,617,368,54,"Equip all",true)
    self.equip.TextSize=23
    self.equip.Activated:Connect(function()
        if self.equip.Active then onEquip(self.item.id) end
    end)
    local close=Style.button(panel,"ClosePreview",408,617,248,54,"Back",false)
    close.TextSize=23
    close.Activated:Connect(onClose)
    return self
end

function SetPreview:update(data,ready,busy,message)
    self.data,self.ready,self.busy,self.message=data,ready,busy,message
    local ownedCount=0
    local selected
    for _,entry in self.cards do
        local item=entry.item
        local owned=data and Inventory.owns(data,item.id)
        local equipped=owned and data.equipped[item.category]==item.id
        entry.owned=owned
        if owned then ownedCount+=1 end
        local chosen=self.selected==item.id
        if chosen then selected=entry end
        entry.card:SetAttribute("Locked",not owned)
        entry.card.BackgroundColor3=chosen and C.line or C.ink
        entry.art.GroupTransparency=owned and 0 or .67
        entry.art.GroupColor3=owned and Color3.new(1,1,1) or Color3.fromRGB(168,171,178)
        entry.name.TextColor3=owned and C.white or C.muted
        entry.state.TextColor3=equipped and C.mint or C.muted
        entry.state.Text=(types[item.category] or "Item").." · "..(equipped and "Equipped" or owned and "Owned" or "Locked")
    end
    self.count.Text=("%d of %d owned"):format(ownedCount,#self.cards)
    if selected then
        self.infoName.Text=selected.item.name
        self.hint.Text=selected.owned and selected.item.description or unlockHint(selected.item)
        self.hint:SetAttribute("UnlockHint",not selected.owned)
    end
    local loadout=data and Inventory.setLoadout(data,self.item.id)
    local changed=false
    for category,id in loadout or {} do
        if data.equipped[category]~=id then changed=true; break end
    end
    local active=ready==true and not busy and changed
    self.equip.Active=active
    self.equip.Selectable=active
    self.equip.AutoButtonColor=active
    self.equip.BackgroundColor3=active and C.purple or C.line
    self.status.Text=message or (busy and "Equipping…" or not ready and "Loading inventory…"
        or not loadout and "Unlock a piece to equip it."
        or not changed and "Set loadout equipped." or "")
end

return SetPreview
