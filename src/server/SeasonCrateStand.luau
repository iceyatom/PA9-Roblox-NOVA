local ServerStorage=game:GetService("ServerStorage")
local Season=require(game.ReplicatedStorage.NOVA.SeasonOne)

local Stand={}
local Mystic=require(game.ReplicatedStorage.NOVA.Mystic)
local Christmas=require(game.ReplicatedStorage.NOVA.Christmas)
local graphite=Color3.fromHex("1c2434")
-- section opens that page of the Shop. A stand without one is display only.
local stands={
    {name="SeasonOneCrateStand",crate=Season,offset=-8,trim=Color3.fromHex("63ddff"),light=Color3.fromHex("9be0ff"),
        section="crates",prompt="BrowseSeasonOneCrates",artwork=function() return ServerStorage:FindFirstChild("NOVASeasonCrateArtwork") end},
    {name="MysticCrateStand",crate=Mystic,offset=8,trim=Color3.fromHex("ffce54"),light=Color3.fromHex("ffce54"),
        section="mystic",prompt="BrowseMysticCrates",artwork=function() return require(script.Parent.MysticArtwork) end},
    {name="ChristmasCrateStand",crate=Christmas,offset=-24,trim=Color3.fromHex("ff5a5f"),light=Color3.fromHex("ffe2b0"),
        section="christmas",prompt="BrowseChristmasCrates",artwork=function() return ServerStorage:FindFirstChild("NOVAChristmasCrateArtwork") end},
}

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

local function addShopPrompt(anchor,stand)
    if not anchor or not stand.section or anchor:FindFirstChild(stand.prompt) then return end
    local prompt=Instance.new("ProximityPrompt")
    prompt.Name=stand.prompt
    prompt:SetAttribute("CrateSection",stand.section)
    prompt:SetAttribute("NOVASeasonCrateShop",true)
    prompt.ObjectText=stand.crate.name
    prompt.ActionText="Browse crates"
    prompt.KeyboardKeyCode=Enum.KeyCode.E
    prompt.GamepadKeyCode=Enum.KeyCode.ButtonR3
    prompt.ClickablePrompt=true
    prompt.MaxActivationDistance=11
    prompt.RequiresLineOfSight=false
    prompt.Parent=anchor
end

local function ensure(lobby,stand)
    local name,crate,trim=stand.name,stand.crate,stand.trim
    local existing=lobby:FindFirstChild(name)
    if existing then
        local anchor=existing:FindFirstChild("Shop interaction")
        addShopPrompt(anchor,stand)
        local sign=anchor and anchor:FindFirstChild("CrateShopSign",true)
        local title=sign and sign:FindFirstChild("Title")
        if title and title:IsA("TextLabel") and stand.section then title.Text=string.upper(crate.name).." SHOP" end
        return existing
    end
    local source=stand.artwork()
    local spawn=lobby:FindFirstChild("LobbySpawn")
    local floor=lobby:FindFirstChild("Floor")
    if not source or not spawn or not floor then return end

    local location=spawn.Position+Vector3.new(24,0,stand.offset)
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
    addShopPrompt(anchor,stand)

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
    label.Text=string.upper(crate.name)..(stand.section and " SHOP" or "")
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
    light.Color=stand.light
    light.Brightness=1.5
    light.Range=14
    light.Parent=anchor
    display.Parent=lobby
    return display
end

function Stand.ensure(lobby)
    for _,stand in stands do ensure(lobby,stand) end
end

return Stand
