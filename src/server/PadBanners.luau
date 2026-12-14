local modes=require(game.ReplicatedStorage.NOVA.PlayModes)
local ink=Color3.fromHex("090b19")
local white=Color3.fromHex("f5f7ff")

local function rounded(parent)
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(.105,0)
    corner.Parent=parent
end

local function banner(anchor,mode,kicker,status)
    local main=mode.id=="duels"
    local name=main and "Billboard" or "Sign"
    local old=anchor:FindFirstChild(name)
    local gui=Instance.new("BillboardGui")
    gui.Name=name
    gui.Size=UDim2.fromScale(main and 30 or 28,main and 10.5 or 9.8)
    gui.StudsOffsetWorldSpace=Vector3.new(0,main and 4 or 5,0)
    gui.MaxDistance=200
    gui.LightInfluence=0
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    local card=Instance.new("Frame")
    card.Name="Card"
    card.Size=UDim2.fromScale(.97,.94)
    card.Position=UDim2.fromScale(.015,.03)
    card.BackgroundColor3=ink
    card.BorderSizePixel=0
    card.Parent=gui
    rounded(card)
    local edge=Instance.new("UIStroke")
    edge.Color=mode.color
    edge.Thickness=2
    edge.Parent=card
    local tint=Instance.new("UIGradient")
    card.BackgroundColor3=Color3.new(1,1,1)
    tint.Color=ColorSequence.new(mode.color:Lerp(ink,.56),ink)
    tint.Rotation=32
    tint.Parent=card

    local art=Instance.new("ImageLabel")
    art.Name="Artwork"
    art.BackgroundTransparency=1
    art.Size=UDim2.fromScale(.44,1)
    art.Image=mode.image
    art.ScaleType=Enum.ScaleType.Crop
    art.Parent=card
    rounded(art)
    local fade=Instance.new("UIGradient")
    fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),
        NumberSequenceKeypoint.new(.55,0),NumberSequenceKeypoint.new(1,1)})
    fade.Parent=art

    local function label(name,value,y,h,color,font)
        local text=Instance.new("TextLabel")
        text.Name=name
        text.BackgroundTransparency=1
        text.Position=UDim2.fromScale(.39,y)
        text.Size=UDim2.fromScale(.575,h)
        text.Text=value
        text.TextColor3=color
        text.Font=font
        text.TextScaled=true
        text.TextXAlignment=Enum.TextXAlignment.Left
        text.Parent=card
        return text
    end
    label("Kicker",kicker,.12,.145,mode.color:Lerp(white,.45),Enum.Font.GothamBold)
    label("Title",mode.title,.305,.32,white,Enum.Font.GothamBlack)
    local line=label("Status",status,.705,.165,Color3.fromHex("d3dbf3"),Enum.Font.GothamBold)
    if old then old:Destroy() end
    gui.Parent=anchor
    return line
end

return function(lobby,count)
    local idle="0 QUEUED   /   0 LIVE"
    banner(lobby.BotPractice.BotSign,modes[1],"SOLO PRACTICE","Choose difficulty")
    local standard=banner(lobby.QueueSign,modes[2],("%d MAPS IN ROTATION"):format(count),idle)
    local party=banner(lobby.PartyGames.PartySign,modes[3],"RANDOM MODIFIER",idle)
    return standard,party
end
