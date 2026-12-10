local ContentProvider=game:GetService("ContentProvider")
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Pack=require(script.Parent.EventHorizonPack)
local Effects=require(script.Parent.EventHorizonEffects)

local Visuals={}
local playing={}
local preloaded={}
local heartbeat
local attribute="EventHorizon"

function Visuals.preload(item)
    if not item or item.visual~="event_horizon" then return end
    local image=Pack.atlases[item.category].image
    if preloaded[image] then return end
    preloaded[image]=true
    task.spawn(function()
        local loaded=false
        local ok=pcall(function()
            ContentProvider:PreloadAsync({image},function(_,status)
                loaded=status==Enum.AssetFetchStatus.Success
            end)
        end)
        if not ok or not loaded then preloaded[image]=nil end
    end)
end

local function visible(root)
    local size=root.AbsoluteSize
    if size.X<=0 or size.Y<=0 then return false end
    local node=root
    while node do
        if node:IsA("GuiObject") then
            if not node.Visible then return false end
            if node.ClipsDescendants then
                local a,b=root.AbsolutePosition,node.AbsolutePosition
                local extent=node.AbsoluteSize
                if a.X+size.X<=b.X or a.Y+size.Y<=b.Y or a.X>=b.X+extent.X or a.Y>=b.Y+extent.Y then return false end
            end
        elseif node:IsA("LayerCollector") and not node.Enabled then return false end
        node=node.Parent
    end
    return root.Parent~=nil
end

local function showFrame(root,entry,index)
    if entry.frame==index then return end
    local atlas=entry.atlas
    root.ImageRectOffset=Vector2.new(2+(index%atlas.columns)*(atlas.width+4),
        2+math.floor(index/atlas.columns)*(atlas.height+4))
    entry.frame=index
end

local function start()
    if heartbeat then return end
    local lastFrame
    heartbeat=RunService.Heartbeat:Connect(function()
        local now=os.clock()
        local tick=math.floor(now*30)
        if lastFrame==tick then return end
        lastFrame=tick
        local step=math.floor(now*Pack.fps)
        local player=Players.LocalPlayer
        local reduce=player and player:GetAttribute("ReducedEffects")==true
        for root,entry in playing do
            if visible(root) then
                local still=reduce or root:GetAttribute("ReducedPrism")==true
                showFrame(root,entry,still and 0 or step%Pack.frames)
                entry.fx=entry.fx or Effects.new(root,entry.kind)
                local compact=root:GetAttribute("CompactPrism")==true or entry.kind=="bullets" and root.AbsoluteSize.Y<12
                Effects.update(entry.fx,now,still==true,compact)
            end
        end
    end)
end

local function unregister(root)
    local entry=playing[root]
    if not entry then return end
    entry.destroy:Disconnect()
    playing[root]=nil
    if heartbeat and not next(playing) then
        heartbeat:Disconnect()
        heartbeat=nil
    end
    return entry
end

function Visuals.clear(root)
    local entry=unregister(root)
    if not entry then return end
    if entry.fx then entry.fx.layer:Destroy() end
    root:SetAttribute(attribute,nil)
    root.Image=""
    root.ImageRectSize=Vector2.zero
    root.ImageRectOffset=Vector2.zero
end

function Visuals.apply(root,item)
    if root:GetAttribute(attribute)==item.id then return true end
    Visuals.clear(root)
    local atlas=Pack.atlases[item.category]
    local entry={atlas=atlas,kind=item.category}
    root:SetAttribute(attribute,item.id)
    root.Image=atlas.image
    root.ImageRectSize=Vector2.new(atlas.width,atlas.height)
    root.ImageColor3=Color3.new(1,1,1)
    root.BackgroundTransparency=1
    root.ScaleType=Enum.ScaleType.Stretch
    root.Rotation=0
    if item.category=="skins" then
        root:SetAttribute("SquareSkin",true)
        root:SetAttribute("SolidSkin",false)
    end
    playing[root]=entry
    entry.destroy=root.Destroying:Connect(function() unregister(root) end)
    local player=Players.LocalPlayer
    local still=root:GetAttribute("ReducedPrism")==true or player and player:GetAttribute("ReducedEffects")==true
    showFrame(root,entry,still and 0 or math.floor(os.clock()*Pack.fps)%Pack.frames)
    start()
    return true
end

return Visuals
