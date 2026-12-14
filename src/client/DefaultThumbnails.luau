-- Thumbnails for items that have no sprite of their own. Each one draws what the item
-- looks like in a match, using the same catalog color and shapes as the real thing.
local W=require(script.Parent.Widgets)
local C=W.colors
local Thumbnails={}
local white=Color3.new(1,1,1)
local outline=W.rgb("05070d")
local slash=W.rgb("f05252")

-- Positions and sizes are fractions of the icon, so every caller can resize it freely.
local function part(root,name,x,y,w,h,color,z,corner,transparency)
    local f=Instance.new("Frame")
    f.Name=name;f.BorderSizePixel=0;f.AnchorPoint=Vector2.new(.5,.5)
    f.Position=UDim2.fromScale(x,y);f.Size=UDim2.fromScale(w,h)
    f.BackgroundColor3=color;f.BackgroundTransparency=transparency or 0;f.ZIndex=z
    f:SetAttribute("BaseTransparency",transparency or 0)
    if corner then
        local c=Instance.new("UICorner");c.CornerRadius=UDim.new(corner,0);c.Parent=f
    end
    f.Parent=root
    return f
end

-- The plain pulse: a solid core inside its soft glow.
local function bullet(root,color)
    part(root,"Glow",.5,.5,.92,.92,color,3,.5,.84)
    part(root,"Core",.5,.5,.64,.64,color,5,.5)
end

-- No trail to show, so use the familiar "none" sign.
local function noTracer(root)
    part(root,"Ring",.5,.5,.8,.8,C.muted,3,.5)
    part(root,"Face",.5,.5,.68,.68,C.ink,4,.5)
    part(root,"SlashOutline",.5,.5,.8,.15,outline,6,.5).Rotation=-45
    part(root,"Slash",.5,.5,.76,.085,slash,7,.5).Rotation=-45
end

-- The player card itself, with the gradient used in the lobby and HUD.
local function background(root,color)
    part(root,"Outline",.5,.5,.96,.68,outline,3,.1)
    part(root,"Border",.5,.5,.91,.63,color:Lerp(white,.35),4,.08)
    local card=part(root,"Card",.5,.5,.83,.55,white,5,.05)
    local gradient=Instance.new("UIGradient")
    gradient.Color=ColorSequence.new(color,C.ink);gradient.Rotation=25;gradient.Parent=card
end

function Thumbnails.apply(label,item)
    local old=label:FindFirstChild("DefaultThumbnail")
    if old then old:Destroy() end
    local draw=item.category=="bullets" and bullet
        or item.category=="tracers" and (item.length or 0)==0 and noTracer
        or item.category=="backgrounds" and background
    if not draw then return false end
    label.Image="";label.ImageRectSize=Vector2.zero;label.ImageRectOffset=Vector2.zero
    local root=Instance.new("Frame")
    root.Name="DefaultThumbnail";root.BackgroundTransparency=1;root.Size=UDim2.fromScale(1,1)
    root.ZIndex=3
    local square=Instance.new("UIAspectRatioConstraint");square.Parent=root
    root.AnchorPoint=Vector2.new(.5,.5);root.Position=UDim2.fromScale(.5,.5)
    draw(root,W.rgb(item.color))
    -- Callers dim or fade an icon through ImageTransparency, so the parts follow it.
    local function fade()
        for _,child in root:GetChildren() do
            local base=child:GetAttribute("BaseTransparency")
            if base then child.BackgroundTransparency=base+(1-base)*label.ImageTransparency end
        end
    end
    fade();root.Parent=label
    local connection=label:GetPropertyChangedSignal("ImageTransparency"):Connect(fade)
    root.Destroying:Once(function() connection:Disconnect() end)
    return true
end
return Thumbnails
