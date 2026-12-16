local CollectionService=game:GetService("CollectionService")
local LobbyWorld=require(script.Parent.LobbyWorld)
local C=LobbyWorld.colors
local SideDuelWorld={}
local padRadius=3.35
local readyTime=1.75
local partyColor=Color3.fromHex("ff51ca")

local function part(parent,name,size,cf,color)
    local p=Instance.new("Part")
    p.Name=name
    p.Size=size
    p.CFrame=cf
    p.Color=color
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CastShadow=false
    p.Parent=parent
    return p
end

local function label(parent,name,value,x,y,w,h,color,font)
    local text=Instance.new("TextLabel")
    text.Name=name
    text.Text=value
    text.Position=UDim2.fromScale(x,y)
    text.Size=UDim2.fromScale(w,h)
    text.BackgroundTransparency=1
    text.TextColor3=color
    text.Font=font or Enum.Font.GothamBold
    text.TextScaled=true
    text.TextTruncate=Enum.TextTruncate.AtEnd
    text.Parent=parent
    return text
end

local function makeSlot(station,screen,cf,index)
    local blue=index==1
    local color=blue and C.blue or C.red
    local side=blue and "Blue" or "Red"
    local slot=Instance.new("Folder")
    slot.Name=side
    slot.Parent=station
    local cylinder=cf*CFrame.Angles(0,0,math.pi/2)
    local diameter=padRadius*2
    local base=part(slot,"Pad",Vector3.new(.56,diameter,diameter),cylinder,C.panel)
    base.Shape=Enum.PartType.Cylinder
    base.Material=Enum.Material.Metal
    base.CanCollide=true
    local rim=part(slot,"LightRing",Vector3.new(.12,diameter-.16,diameter-.16),cylinder*CFrame.new(.27,0,0),color)
    rim.Shape=Enum.PartType.Cylinder
    part(slot,"StandingSurface",Vector3.new(.14,diameter-.9,diameter-.9),cylinder*CFrame.new(.32,0,0),C.ink).Shape=Enum.PartType.Cylinder
    local glow=Instance.new("PointLight")
    glow.Color=color
    glow.Range=11
    glow.Brightness=1.65
    glow.Enabled=false
    glow.Parent=rim
    rim.Color=C.panel:Lerp(color,.55)

    local x=blue and .055 or .585
    local panel=Instance.new("Frame")
    panel.Name=side
    panel.Position=UDim2.fromScale(x,.235)
    panel.Size=UDim2.fromScale(.36,.55)
    panel.BorderSizePixel=0
    panel.BackgroundColor3=C.panel:Lerp(color,.12)
    panel.Parent=screen
    local border=Instance.new("UIStroke")
    border.Thickness=2
    border.Color=color
    border.Transparency=.5
    border.Parent=panel
    label(panel,"Seat",string.upper(side),.08,.055,.84,.12,color,Enum.Font.Code)
    local portrait=Instance.new("ImageLabel")
    portrait.Name="Avatar"
    portrait.AnchorPoint=Vector2.new(.5,0)
    portrait.Position=UDim2.fromScale(.5,.205)
    portrait.Size=UDim2.fromScale(.65,.56)
    portrait.ScaleType=Enum.ScaleType.Fit
    portrait.BackgroundTransparency=1
    portrait.ZIndex=2
    portrait.Visible=false
    portrait.Parent=panel
    CollectionService:AddTag(portrait,"NOVASideDuelPortrait")
    label(panel,"Open","+",.25,.28,.5,.32,C.muted)
    label(panel,"Player","OPEN PAD",.07,.80,.86,.13,C.muted)
end

local function stationName(index)
    return ("Station%02d"):format(index)
end

local function makeStation(parent,floor,index,z)
    local station=Instance.new("Model")
    station.Name=stationName(index)
    station.Parent=parent
    local left=-floor.Size.X/2
    local floorTop=floor.CFrame*CFrame.new(0,floor.Size.Y/2,0)
    local wallPosition=(floorTop*CFrame.new(left+1.55,5.65,z)).Position
    local cf=CFrame.lookAt(wallPosition,wallPosition+floorTop.RightVector,floorTop.UpVector)
    local monitor=part(station,"Monitor",Vector3.new(13.8,7.2,.55),cf,C.ink)
    monitor.Material=Enum.Material.Metal
    local gui=Instance.new("SurfaceGui")
    gui.Name="Matchup"
    gui.Face=Enum.NormalId.Front
    gui.LightInfluence=0
    gui.MaxDistance=85
    gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
    gui.CanvasSize=Vector2.new(690,360)
    gui.Parent=monitor
    label(gui,"Title","",.055,.065,.89,.115,C.white,Enum.Font.GothamBlack)
    label(gui,"Versus","VS",.43,.43,.14,.14,C.white,Enum.Font.GothamBlack)
    label(gui,"Status","STEP ON A PAD",.055,.83,.89,.10,C.muted,Enum.Font.Code)
    local padOrigin=floorTop*CFrame.new(left+9,.29,z)
    makeSlot(station,gui,padOrigin*CFrame.new(0,0,3.65),1)
    makeSlot(station,gui,padOrigin*CFrame.new(0,0,-3.65),2)
end

local function bindSlot(station,screen,side,color)
    local slot=station[side]
    local card=screen[side]
    local rim=slot.LightRing
    return {folder=slot,color=color,base=slot.Pad,rim=rim,top=slot.StandingSurface,glow=rim.PointLight,
        portrait=card.Avatar,empty=card.Open,name=card.Player,border=card.UIStroke}
end

function SideDuelWorld.build(lobby)
    local model=lobby:FindFirstChild("SideDuels")
    if not model then
        local floor=lobby:FindFirstChild("Floor")
        if not floor or not floor:IsA("BasePart") then return {} end
        model=Instance.new("Model")
        model.Name="SideDuels"
        model:SetAttribute("NOVAOwned",true)
        for i,z in {54,38,22,6} do
            makeStation(model,floor,i,z)
        end
        model.Parent=lobby
    end
    local stations={}
    for i=1,4 do
        local station=model[stationName(i)]
        local screen=station.Monitor.Matchup
        local party=i>=3
        screen.Title.Text=("%s   /   %02d"):format(party and "PARTY GAMES 1V1" or "DIRECT 1V1",i)
        screen.Title.TextColor3=party and partyColor or C.white
        stations[i]={party=party,slots={bindSlot(station,screen,"Blue",C.blue),bindSlot(station,screen,"Red",C.red)},status=screen.Status}
    end
    return stations
end

local function findOccupant(slot,players)
    local closest,distance
    for _,player in players do
        local character=player.Character
        if LobbyWorld.onPad(slot.folder,character,"Pad",padRadius) then
            if player==slot.occupant then return player end
            local offset=character.HumanoidRootPart.Position-slot.base.Position
            local squared=offset.X*offset.X+offset.Z*offset.Z
            if not distance or squared<distance or squared==distance and player.UserId<closest.UserId then
                closest,distance=player,squared
            end
        end
    end
    return closest
end

function SideDuelWorld.waitingPlayer(station,players)
    local blue,red=table.unpack(station.slots)
    local left,right=blue.occupant,red.occupant
    if players then
        left,right=findOccupant(blue,players),findOccupant(red,players)
    end
    if left and not right then return left,1 end
    if right and not left then return right,2 end
    return nil
end

local function setOccupant(slot,player)
    if slot.occupant==player then return end
    slot.occupant=player
    local occupied=player~=nil
    slot.portrait:SetAttribute("OccupantUserId",player and player.UserId>0 and player.UserId or nil)
    slot.name.Text=occupied and player.DisplayName or "OPEN PAD"
    slot.name.TextColor3=occupied and C.white or C.muted
    slot.empty.Text=occupied and string.upper(string.sub(player.DisplayName,1,1):match("%a") or "?") or "+"
    slot.glow.Enabled=occupied
    slot.rim.Material=occupied and Enum.Material.Neon or Enum.Material.SmoothPlastic
    slot.rim.Color=occupied and slot.color or C.panel:Lerp(slot.color,.55)
    slot.top.Color=occupied and C.ink:Lerp(slot.color,.35) or C.ink
    slot.border.Transparency=occupied and 0 or .5
end

function SideDuelWorld.update(stations,players,now,pair)
    for _,station in stations do
        local blue,red=table.unpack(station.slots)
        local left,right=findOccupant(blue,players),findOccupant(red,players)
        if left~=blue.occupant or right~=red.occupant then station.readyAt=nil end
        setOccupant(blue,left)
        setOccupant(red,right)
        local ready=left and right
        if ready then
            station.readyAt=station.readyAt or now+readyTime
            if now>=station.readyAt and pair(left,right,station.party) then
                setOccupant(blue,nil)
                setOccupant(red,nil)
                station.readyAt=nil
                ready,left,right=nil,nil,nil
            end
        end
        station.status.Text=ready and "HOLD POSITION   /   STARTING" or (left or right) and "WAITING FOR A RIVAL" or "STEP ON A PAD"
        station.status.TextColor3=ready and C.white or C.muted
    end
end

return SideDuelWorld
