local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Content=game:GetService("ContentProvider")
local Assets=require(script.Parent.PrestigeAssets)
local Halo=require(script.Parent.SupernovaAssets).halo
local Visuals={}
local layouts={
    skins={8,2,120,120}, bullets={12,250,72,72},
    tracers={4,326,240,64}, backgrounds={4,530,240,112},
}
local entries,preloaded={},{}
local connection
local spillSizes={
    skins=Vector2.new(2.35,2.35),
    bullets=Vector2.new(2.65,2.65),
    tracers=Vector2.new(.55,1.3),
}
local radiance={
    ["prestige-00"]={name="BronzeChevronSpill",color=Color3.fromHex("ff853b"),peak=0},
    ["prestige-01"]={name="SilverBulletSpill",color=Color3.fromHex("64c3ff"),peak=0},
    ["prestige-02"]={name="EmeraldDaggerSpill",color=Color3.fromHex("16f584"),peak=0},
    ["prestige-03"]={name="SapphireShieldSpill",color=Color3.fromHex("297bff"),peak=0},
    ["prestige-04"]={name="AmethystAxeSpill",color=Color3.fromHex("ad49ff"),peak=0},
    ["prestige-05"]={name="RubyWarhammerSpill",color=Color3.fromHex("ff3b65"),peak=0},
    ["prestige-06"]={name="LightningTridentSpill",color=Color3.fromHex("23d6ff"),peak=0},
    ["prestige-07"]={name="CrystalScepterSpill",color=Color3.fromHex("35ebcc"),peak=0},
    ["prestige-08"]={name="InfernalCrownSpill",color=Color3.fromHex("ff5b23"),peak=0},
    ["prestige-master"]={name="CosmicStarSpill",color=Color3.fromHex("ac50ff"),peak=5},
    ["prestige-09"]={name="VoidPhoenixSpill",color=Color3.fromHex("e83dff"),peak=0},
    ["prestige-10"]={name="CelestialDragonSpill",color=Color3.fromHex("32bcff"),peak=0},
}
local function newSpill(root,category,style)
    local size=spillSizes[category]
    if not size then return nil end
    local halo=Instance.new("ImageLabel")
    halo.Name=style.name
    halo.BackgroundTransparency=1
    halo.AnchorPoint=Vector2.new(.5,.5)
    halo.Position=UDim2.fromScale(category=="tracers" and .73 or .5,.5)
    halo.Size=UDim2.fromScale(size.X,size.Y)
    halo.Image=Halo
    halo.ImageColor3=style.color
    halo.ImageTransparency=1
    halo.ZIndex=root.ZIndex
    halo.Parent=root
    return halo
end
local function visible(root)
    local node=root
    while node do
        if node:IsA("GuiObject") then
            if not node.Visible then return false end
            if node.ClipsDescendants then
                local a,b=root.AbsolutePosition,root.AbsoluteSize
                local c,d=node.AbsolutePosition,node.AbsoluteSize
                if a.X+b.X<=c.X or a.Y+b.Y<=c.Y or a.X>=c.X+d.X or a.Y>=c.Y+d.Y then return false end
            end
        elseif (node:IsA("ScreenGui") or node:IsA("DockWidgetPluginGui")) and not node.Enabled then return false end
        node=node.Parent
    end
    return root.AbsoluteSize.X>0 and root.AbsoluteSize.Y>0
end
local function frame(root,entry,index)
    if entry.frame==index then return end
    entry.frame=index
    local columns,y,w,h=table.unpack(entry.layout)
    root.ImageRectOffset=Vector2.new(2+(index%columns)*(w+4),y+math.floor(index/columns)*(h+4))
end
function Visuals.preload(item)
    local asset=item and Assets[item.prestigePack]
    if not asset or preloaded[asset] then return end
    preloaded[asset]=true
    task.spawn(function()
        local image=Instance.new("ImageLabel")
        image.Image=asset
        local loaded=false
        local ok=pcall(function()
            Content:PreloadAsync({image},function(_,status)
                if status==Enum.AssetFetchStatus.Success then loaded=true end
            end)
        end)
        loaded=loaded or image.IsLoaded
        image:Destroy()
        if not ok or not loaded then preloaded[asset]=nil end
    end)
end
function Visuals.clear(root)
    local entry=entries[root]
    if not entry then return end
    entry.destroy:Disconnect()
    if entry.spill then entry.spill:Destroy() end
    root:SetAttribute("PrestigeArtwork",nil)
    entries[root]=nil
    if not next(entries) and connection then connection:Disconnect();connection=nil end
end
function Visuals.apply(root,item)
    local old=entries[root]
    if old and old.id==item.id then return true end
    Visuals.clear(root)
    local layout=layouts[item.category]
    local asset=Assets[item.prestigePack]
    if not layout or not asset then return false end
    local style=radiance[item.prestigePack]
    local entry={id=item.id,layout=layout,start=os.clock(),fps=style and item.category=="tracers" and 18 or 8}
    if style then
        entry.spill=newSpill(root,item.category,style)
        entry.peak=style.peak
    end
    entries[root]=entry
    root:SetAttribute("PrestigeArtwork",item.id)
    root.BackgroundTransparency=1
    root.Image=asset
    root.ImageColor3=Color3.new(1,1,1)
    root.ScaleType=(item.category=="backgrounds" or item.category=="tracers") and Enum.ScaleType.Stretch or Enum.ScaleType.Fit
    root.ImageRectSize=Vector2.new(layout[3],layout[4])
    frame(root,entry,0)
    entry.destroy=root.Destroying:Once(function() Visuals.clear(root) end)
    if not connection then
        connection=Run.Heartbeat:Connect(function()
            local player=Players.LocalPlayer
            local reduced=player and player:GetAttribute("ReducedEffects")==true
            local now=os.clock()
            for image,active in entries do
                if visible(image) then
                    local still=reduced or image:GetAttribute("ReducedPrism")==true
                    local pose=(now-active.start)*active.fps
                    frame(image,active,still and 0 or math.floor(pose)%12)
                    local spill=active.spill
                    if spill then
                        local pulse=(.5+.5*math.cos((pose-active.peak)*math.pi/6))^4
                        spill.Visible=not still
                        spill.ImageTransparency=1-(1-image.ImageTransparency)*(.24+.16*pulse)
                        spill.ZIndex=image.ZIndex
                    end
                end
            end
        end)
    end
    return true
end
return Visuals
