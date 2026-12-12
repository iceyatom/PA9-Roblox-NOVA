local ServerStorage=game:GetService("ServerStorage")
local Season=require(game.ReplicatedStorage.NOVA.SeasonOne)

local Stand={}
local Mystic=require(game.ReplicatedStorage.NOVA.Mystic)
local graphite=Color3.fromHex("1c2434")
local cyan=Color3.fromHex("63ddff")

local function part(parent,name,size,cf,color,material,solid)
    local object=Instance.new("Part")
    object.Name=name
    object.Size=size
    object.CFrame=cf
    object.Color=color
    object.Material=material
    object.Anchored=true
    object.CanCollide=solid==true
    object.CanTouch=false
    object.CanQuery=solid==true
    object.Parent=parent
    return object
end

local function ensure(lobby,mystic)
    local name=mystic and "MysticCrateStand" or "SeasonOneCrateStand"
    local crate=mystic and Mystic or Season
    local trim=mystic and Color3.fromHex("ffce54") or cyan
    local existing=lobby:FindFirstChild(name)
    if existing then return existing end
    local source=mystic and require(script.Parent.MysticArtwork) or ServerStorage:FindFirstChild("NOVASeasonCrateArtwork")
    local spawn=lobby:FindFirstChild("LobbySpawn")
    local floor=lobby:FindFirstChild("Floor")
    if not source or not spawn or not floor then return end

    local location=spawn.Position+Vector3.new(24,0,mystic and 8 or -8)
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={floor}
    local ground=workspace:Raycast(location+Vector3.new(0,20,0),Vector3.new(0,-60,0),ray)
    if not ground then return end

    local target=ground.Position
    local view=CFrame.lookAt(target,Vector3.new(spawn.Position.X,target.Y,spawn.Position.Z))
    local display=Instance.new("Model")
    display.Name=name
    display:SetAttribute("NOVAOwned",true)
    part(display,"Plinth",Vector3.new(11.2,.48,8),view*CFrame.new(0,.24,0),graphite,Enum.Material.Metal,true)
    part(display,"Deck trim",Vector3.new(10.9,.10,7.7),view*CFrame.new(0,.53,0),trim,Enum.Material.Neon)
    part(display,"Crate deck",Vector3.new(10.6,.24,7.4),view*CFrame.new(0,.699,0),graphite,Enum.Material.DiamondPlate,true)

    local model=source:Clone()
    model.Name=crate.name
    local _,size=model:GetBoundingBox()
    model:PivotTo(view*CFrame.new(0,.82+size.Y/2,0))
    model.Parent=display
    local body=part(display,"Crate collision",size*.94,view*CFrame.new(0,.82+size.Y/2,0),graphite,Enum.Material.SmoothPlastic,true)
    body.Transparency=1
    body.CastShadow=false

    local anchor=part(display,"Shop interaction",Vector3.one,view*CFrame.new(0,3.6,-size.Z/2-.25),graphite,Enum.Material.SmoothPlastic)
    anchor.Transparency=1
    anchor.CastShadow=false
    local prompt=Instance.new("ProximityPrompt")
    prompt.Name=mystic and "BrowseMysticCrates" or "BrowseSeasonOneCrates"
    prompt:SetAttribute("CrateSection",mystic and "mystic" or "crates")
    prompt:SetAttribute("NOVASeasonCrateShop",true)
    prompt.ObjectText=crate.name
    prompt.ActionText="Browse crates"
    prompt.KeyboardKeyCode=Enum.KeyCode.E
    prompt.GamepadKeyCode=Enum.KeyCode.ButtonR3
    prompt.ClickablePrompt=true
    prompt.MaxActivationDistance=11
    prompt.RequiresLineOfSight=false
    prompt.Parent=anchor

    local signAnchor=Instance.new("Attachment")
    signAnchor.Position=Vector3.new(0,size.Y+.15,0)
    signAnchor.Parent=anchor
    local sign=Instance.new("BillboardGui")
    sign.Name="CrateShopSign"
    sign.Size=UDim2.fromOffset(230,38)
    sign.LightInfluence=0
    sign.MaxDistance=90
    sign.Parent=signAnchor
    local label=Instance.new("TextLabel")
    label.Name="Title"
    label.Size=UDim2.fromScale(1,1)
    label.BackgroundColor3=Color3.fromHex("101827")
    label.BackgroundTransparency=.12
    label.Text=string.upper(crate.name).." SHOP"
    label.TextSize=18
    label.TextColor3=Color3.fromHex("e8f6ff")
    label.Font=Enum.Font.GothamBold
    label.Parent=sign
    local border=Instance.new("UIStroke")
    border.Color=trim
    border.Transparency=.58
    border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    border.Parent=label
    local corners=Instance.new("UICorner")
    corners.CornerRadius=UDim.new(0,7)
    corners.Parent=label

    local light=Instance.new("PointLight")
    light.Color=mystic and trim or Color3.fromHex("9be0ff")
    light.Brightness=1.5
    light.Range=14
    light.Parent=anchor
    display.Parent=lobby
    return display
end

function Stand.ensure(lobby)
    local season=ensure(lobby,false)
    ensure(lobby,true)
    return season
end

return Stand
