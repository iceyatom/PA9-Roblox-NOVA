-- Lifecycle for limited-time packs: sprite loops, visibility, Reduced Effects and cleanup.
-- It has no look of its own. Each module in HolidayPacks draws its own skin, bullet, tracer and card.
local Geometry=require(script.Parent.CosmeticGeometry)
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Content=game:GetService("ContentProvider")
local Packs=require(script.Parent.ChristmasPacks)
local halo=require(script.Parent.SupernovaAssets).halo
local V={};local entries={};local connection;local preloaded={}
local kinds={skins="skin",bullets="bullet",tracers="tracer",backgrounds="card"}

function V.preload(item)
    if not item or item.visual~="holiday" then return end
    local pack=Packs.byKey[item.holiday]
    for _,id in pack.sheets do
        if id~="" and not preloaded[id] then
            preloaded[id]=true
            task.spawn(function()
                local loaded=false
                local ok=pcall(function() Content:PreloadAsync({id},function(_,status) if status==Enum.AssetFetchStatus.Success then loaded=true end end) end)
                if not ok or not loaded then preloaded[id]=nil end
            end)
        end
    end
end
local function visible(root)
    if not root.Parent or root.AbsoluteSize.X<=0 or root.AbsoluteSize.Y<=0 then return false end
    local node=root
    while node do
        if node:IsA("GuiObject") then
            if not node.Visible then return false end
            if node.ClipsDescendants then
                local a,b=root.AbsolutePosition,root.AbsoluteSize;local c,d=node.AbsolutePosition,node.AbsoluteSize
                if a.X+b.X<c.X or a.Y+b.Y<c.Y or a.X>c.X+d.X or a.Y>c.Y+d.Y then return false end
            end
        elseif (node:IsA("ScreenGui") or node:IsA("DockWidgetPluginGui")) and not node.Enabled then return false end
        node=node.Parent
    end
    return true
end
local function reduced(root)
    local p=Players.LocalPlayer
    return root:GetAttribute("ReducedPrism")==true or p and p:GetAttribute("ReducedEffects")==true
end

-- cell={sheet,x,y,size,columns,frames[,height]}. A negative rect size flips the image.
local function setCell(label,pack,cell,index,flipX,flipY)
    local width,height=cell[4],cell[7] or cell[4]
    label.ImageRectSize=Vector2.new(flipX and -width or width,flipY and -height or height)
    label.ImageRectOffset=Vector2.new(cell[2]+(index%cell[5]+(flipX and 1 or 0))*width,
        cell[3]+(math.floor(index/cell[5])+(flipY and 1 or 0))*height)
end
-- A tracer is rotated to follow its shot, so one fired left would draw everything upside down.
-- While such a tracer updates, mirrorHeight reflects it vertically; flames still rise, sleighs stay upright.
local mirrorHeight
local sprites=setmetatable({},{__mode="k"})
local function refresh(label) local s=sprites[label];setCell(label,s.pack,s.cell,s.index,s.flipX,s.flipY) end
local Kit={};Kit.__index=Kit
function Kit:color(hex) return Color3.fromHex(hex) end
local function place(self,object,name)
    object.Name=name;object.AnchorPoint=Vector2.new(.5,.5);object.BorderSizePixel=0
    object.ZIndex=self.fx.ZIndex;object.Parent=self.fx
    return object
end
-- A sprite from this pack's own sheet.
-- reads marks lettering, which turns the right way up instead of being mirrored.
function Kit:sprite(name,tint,reads)
    local cell=assert(self.pack.cells[name],name)
    local f=Instance.new("ImageLabel");f.BackgroundTransparency=1;f.Image=self.pack.sheets[cell[1]]
    sprites[f]={pack=self.pack,cell=cell,index=0,reads=reads};table.insert(self.sprites,f);refresh(f)
    if tint then f.ImageColor3=Color3.fromHex(tint) end
    return place(self,f,name)
end
-- Draws the skin or bullet itself at this point in the layer order: whatever the pack made
-- earlier sits behind it and whatever it makes later sits in front.
function Kit:body()
    local f=self:sprite(self.kind);f.Position=UDim2.fromScale(.5,.5);f.Size=UDim2.fromScale(1,1)
    self.root.Image="";self.bodyLabel=f
end
function Kit:frame(label,name,index)
    local s=sprites[label];local cell=self.pack.cells[name];index=math.floor(index)%cell[6]
    if s.index~=index or s.cell~=cell then s.index=index;s.cell=cell;refresh(label) end
end
-- Faces a sprite left or right.
function Kit:mirror(label,on) local s=sprites[label];if (s.flipX or false)~=on then s.flipX=on;refresh(label) end end
function Kit:box(hex,round)
    local f=Instance.new("Frame");f.BackgroundColor3=Color3.fromHex(hex)
    if round then local c=Instance.new("UICorner");c.CornerRadius=UDim.new(round==true and 1 or round,0);c.Parent=f end
    return place(self,f,"Shape")
end
function Kit:ring(hex,width)
    local f=self:box(hex,true);f.BackgroundTransparency=1
    local s=Instance.new("UIStroke");s.Name="Ring";s.Color=Color3.fromHex(hex);s.Thickness=width or 1;s.Parent=f
    return f
end
function Kit:glow(hex)
    local f=Instance.new("ImageLabel");f.BackgroundTransparency=1;f.Image=halo;f.ImageColor3=Color3.fromHex(hex)
    return place(self,f,"Glow")
end
function Kit.put(f,x,y,w,h,rotation,alpha)
    rotation=rotation or 0
    if mirrorHeight then
        local s=sprites[f]
        y=mirrorHeight-y;rotation=(s and s.reads and 180 or 0)-rotation
    end
    f.Position=UDim2.fromOffset(x,y);f.Size=UDim2.fromOffset(w,h or w);f.Rotation=rotation
    if alpha then
        alpha=math.clamp(alpha,0,1)
        local stroke=f:FindFirstChild("Ring")
        if stroke then stroke.Transparency=1-alpha
        elseif f:IsA("ImageLabel") then f.ImageTransparency=1-alpha else f.BackgroundTransparency=1-alpha end
    end
end
function Kit.line(f,x1,y1,x2,y2,width,alpha)
    local dx,dy=x2-x1,y2-y1
    Kit.put(f,(x1+x2)/2,(y1+y2)/2,math.sqrt(dx*dx+dy*dy)+.6,width,math.deg(math.atan2(dy,dx)),alpha)
end
-- Maps a pixel of the 1024x512 card art to the cropped card on screen: x, y, scale.
function Kit.art(ax,ay,w,h)
    local s=math.max(w/1024,h/512)
    return w/2+(ax-512)*s,h/2+(ay-256)*s,s
end
function Kit.tint(f,hex) f[f:IsA("ImageLabel") and "ImageColor3" or "BackgroundColor3"]=Color3.fromHex(hex) end
function Kit.show(f,on) f.Visible=on end
-- Fewer pieces for crowded or low-detail scenes.
function Kit:count(full,compact) return self.compact and (compact or math.ceil(full/3)) or full end

local function step(e,now)
    local still=reduced(e.root)
    local t=still and e.seed or now-e.born+e.seed
    local size=Geometry.size(e.root)
    if e.fx and (e.kind=="tracer" or e.kind=="card") then
        -- Trails keep their proportions in square icons and while a new shot's tail is still short.
        -- Cards that show the whole picture (Fit) keep their effects on that picture.
        local w,h=size.X,size.Y
        if e.kind=="tracer" then h=math.min(h,w*.22)
        elseif e.root.ScaleType==Enum.ScaleType.Fit then h=math.min(h,w/2);w=h*2 end
        if e.width~=w or e.height~=h then e.width=w;e.height=h;e.fx.Size=UDim2.fromOffset(w,h) end
        size=Vector2.new(w,h)
    end
    if e.loop then
        local index=still and 0 or math.floor((now-e.born)*e.fps)%e.loop[6]
        if index~=e.index then e.index=index;setCell(e.art or e.root,e.pack,e.loop,index) end
    end
    -- The last value is the sprite loop's phase (0-1), for effects that must land on a frame.
    if not e.update then return end
    if e.kind=="tracer" then
        local flipped=math.cos(math.rad(e.root.AbsoluteRotation))<-.001
        if flipped~=e.flipped then
            e.flipped=flipped
            for _,f in e.sprites do local s=sprites[f];s.flipY=flipped and not s.reads;refresh(f) end
        end
        mirrorHeight=flipped and size.Y or nil
    end
    e.update(t,size.X,size.Y,e.loop and not still and (now-e.born)*e.fps/e.loop[6]%1 or 0)
    mirrorHeight=nil
end
local function start()
    if connection then return end
    connection=Run.Heartbeat:Connect(function()
        local now=os.clock()
        for root,e in entries do if visible(root) then step(e,now) end end
        if not next(entries) then connection:Disconnect();connection=nil end
    end)
end
function V.clear(root)
    if not root:GetAttribute("Holiday") then return end
    local e=entries[root];if e and e.destroying then e.destroying:Disconnect() end;entries[root]=nil
    local fx=root:FindFirstChild("HolidayEffects");if fx then fx:Destroy() end
    root:SetAttribute("Holiday",nil)
end
function V.apply(root,item)
    if type(item)~="table" or item.visual~="holiday" then return false end
    local pack=Packs.byKey[item.holiday]
    if not pack then return false end
    if root:GetAttribute("Holiday")==item.id then return true end
    V.clear(root);root:SetAttribute("Holiday",item.id)
    local kind=kinds[item.category]
    root.Image="";root.ImageColor3=Color3.new(1,1,1);root.ImageTransparency=0;root.Rotation=0;root.BackgroundTransparency=1
    root.ImageRectSize=Vector2.zero;root.ImageRectOffset=Vector2.zero
    root.ScaleType=kind=="card" and Enum.ScaleType.Crop or Enum.ScaleType.Fit
    local e={root=root,pack=pack,kind=kind,seed=math.random()*6.283,born=os.clock()}
    if kind=="card" then root.Image=pack.sheets.card
    elseif kind~="tracer" then
        local cell=pack.cells[kind];root.Image=pack.sheets[cell[1]];setCell(root,pack,cell,0)
        if cell[6]>1 then e.loop=cell;e.fps=pack.fps or 8 end
        if kind=="skin" then root:SetAttribute("SquareSkin",true);root:SetAttribute("SolidSkin",false) end
    end
    if pack[kind] then
        local fx=Instance.new("Frame");fx.Name="HolidayEffects";fx.BackgroundTransparency=1;fx.Size=UDim2.fromScale(1,1)
        fx.AnchorPoint=Vector2.new(.5,.5);fx.Position=UDim2.fromScale(.5,.5);e.fx=fx
        fx.ZIndex=root.ZIndex;fx.ClipsDescendants=kind=="card";fx.Parent=root
        local trails=0
        if kind=="tracer" then for other,old in entries do if old.kind=="tracer" and visible(other) then trails+=1 end end end
        local kit=setmetatable({fx=fx,pack=pack,root=root,kind=kind,sprites={},
            compact=kind=="tracer" and (reduced(root) or root:GetAttribute("CompactPrism")==true or trails>=8)},Kit)
        e.update=pack[kind](kit);e.art=kit.bodyLabel;e.sprites=kit.sprites;e.flipped=false
    end
    entries[root]=e;e.destroying=root.Destroying:Once(function() entries[root]=nil end)
    step(e,os.clock());start()
    return true
end
return V
