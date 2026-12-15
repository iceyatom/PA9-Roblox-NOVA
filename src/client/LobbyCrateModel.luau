-- Miniature of the graphite Season 1 case, with independent body and hinged lid.
local Model={}
local graphite=Color3.fromHex("242e40")
local steel=Color3.fromHex("9fabba")
local gold=Color3.fromHex("c9a659")

local function part(parent,name,size,x,y,z,color,material)
    local object=Instance.new("Part")
    object.Name=name
    object.Size=size
    object.CFrame=CFrame.new(x,y,z)
    object.Color=color
    object.Material=material or Enum.Material.Metal
    object.Anchored=true
    object.CanCollide=false
    object.CanTouch=false
    object.CanQuery=false
    object.CastShadow=false
    object.Parent=parent
    return object
end

-- Snow, candy-cane straps and holly. Lid pieces join the lid so they swing with it.
local function holiday(model,lid)
    local smooth=Enum.Material.SmoothPlastic
    local red,white=Color3.fromHex("a83a3c"),Color3.fromHex("f6f3ee")
    local snow,green=Color3.fromHex("f4f9ff"),Color3.fromHex("2f7049")
    for side=-1,1,2 do
        for band=0,6 do
            part(lid,"Candy strap",Vector3.new(.20,.07,1.96/7),.88*side,1.215,-.84+band*.28,band%2==0 and white or red,smooth)
        end
        for band=0,3 do
            part(model,"Candy strap",Vector3.new(.20,.14,.06),.88*side,.13+band*.14,-.97,band%2==0 and white or red,smooth)
        end
        part(lid,"Snow",Vector3.new(.40,.10,1.98),1.34*side,1.20,0,snow,smooth)
        part(lid,"Snow",Vector3.new(1.52,.10,.34),0,1.20,.82*side,snow,smooth)
        part(lid,"Green rib",Vector3.new(1.50,.05,.10),0,1.18,.24*side,green)
        for index,drop in {.20,.12,.16} do
            part(lid,"Snow drip",Vector3.new(.20,drop,.07),(index-2)*.42,1.16-drop/2,1.0*side,snow,smooth)
            part(lid,"Snow drip",Vector3.new(.07,drop,.22),1.56*side,1.16-drop/2,(index-2)*.55,snow,smooth)
        end
        part(model,"Holly leaf",Vector3.new(.24,.11,.04),.14*side,.86,-1.03,green,smooth).CFrame*=CFrame.Angles(0,0,math.rad(28*side))
    end
    for index=-1,1 do
        local berry=part(model,"Holly berry",Vector3.one*.10,index*.055,index==0 and .88 or .82,-1.06,red,smooth)
        berry.Shape=Enum.PartType.Ball
    end
end

function Model.new(crate,spot)
    local mystic=crate.id=="crate_mystic"
    local christmas=crate.id=="crate_christmas"
    local graphite=mystic and Color3.fromHex("652684") or christmas and Color3.fromHex("a83a3c") or graphite
    local steel=mystic and Color3.fromHex("ffce54") or christmas and Color3.fromHex("c5cdd4") or steel
    local gold=mystic and Color3.fromHex("fff09a") or christmas and Color3.fromHex("f0b73a") or gold
    local glow=mystic and Color3.fromHex("e484ff") or christmas and Color3.fromHex("ffd65c") or Color3.fromRGB(101,225,255)
    if crate.id=="crate_stream" then
        graphite=Color3.fromHex("211f2b")
        steel=Color3.fromHex("a51e42")
        gold=Color3.fromHex("ff4562")
        glow=Color3.fromHex("ff3350")
    end
    local model=Instance.new("Model")
    model.Name=crate.name
    model.WorldPivot=CFrame.identity
    local lid=Instance.new("Model")
    lid.Name="Lid"
    lid.WorldPivot=CFrame.new(0,.98,.93)
    lid.Parent=model
    part(model,"Base",Vector3.new(3.05,.22,1.9),0,.13,0,graphite)
    for side=-1,1,2 do
        part(model,"Side",Vector3.new(.16,.80,1.9),1.40*side,.55,0,graphite)
        part(model,"Wall",Vector3.new(2.86,.80,.14),0,.55,.9*side,graphite)
        part(model,"Rim",Vector3.new(3.10,.09,.11),0,.95,.92*side,steel)
        part(model,"Side rim",Vector3.new(.11,.09,1.9),1.48*side,.95,0,steel)
        part(model,"Latch",Vector3.new(.21,.27,.09),.88*side,.82,-.99,gold)
        part(model,"Light strip",Vector3.new(.38,.048,.04),.87*side,.34,-.99,glow,Enum.Material.Neon)
        part(lid,"Rail",Vector3.new(3.1,.10,.16),0,1.10,.9*side,steel)
        for endSide=-1,1,2 do
            part(model,"Corner guard",Vector3.new(.25,.28,.24),1.42*side,.21,.88*endSide,steel)
            part(lid,"Lid guard",Vector3.new(.25,.22,.24),1.42*side,1.10,.88*endSide,steel)
        end
    end
    part(lid,"Lid plate",Vector3.new(3.03,.17,1.93),0,1.08,0,mystic and steel or christmas and Color3.fromHex("2f7049") or graphite)
    for rail=-1,1 do
        if christmas then break end
        part(lid,"Lid rib",Vector3.new(.10,.04,1.68),rail*.64,1.18,0,steel)
    end
    if christmas then holiday(model,lid) end
    local interior=part(model,"Interior glow",Vector3.new(2.58,.08,1.52),0,.28,0,glow,Enum.Material.Neon)
    local light=Instance.new("PointLight")
    light.Color=glow;light.Range=7;light.Brightness=0;light.Parent=interior

    local plate=part(model,"Name plate",Vector3.new(.68,.40,.08),0,.61,-.99,gold)
    local surface=Instance.new("SurfaceGui")
    surface.Face=Enum.NormalId.Front;surface.CanvasSize=Vector2.new(100,60);surface.LightInfluence=.1;surface.Parent=plate
    if crate.id=="crate_season1" or crate.id=="crate_stream" then
        local mark=Instance.new("TextLabel")
        mark.Name="SeasonMark";mark.Size=UDim2.fromScale(.88,.85);mark.Position=UDim2.fromScale(.06,.075)
        mark.Font=Enum.Font.GothamBlack;mark.Text=crate.id=="crate_stream" and "LIVE" or "S1";mark.TextColor3=gold;mark.TextScaled=true
        mark.BackgroundColor3=graphite;mark.Parent=surface
    elseif crate.image then
        local mark=Instance.new("ImageLabel")
        mark.Size=UDim2.fromScale(1,1);mark.BackgroundColor3=graphite;mark.Image=crate.image;mark.ScaleType=Enum.ScaleType.Fit
        mark.Parent=surface
    end
    model:PivotTo(spot)
    return model,lid,interior,light
end

function Model.open(model,lid,scale,angle)
    lid:PivotTo(model:GetPivot()*CFrame.new(0,.98*scale,.93*scale)*CFrame.Angles(angle,0,0))
end

return Model
