local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local W=require(script.Parent.Widgets)
local Portrait=require(script.Parent.Portrait)
local C=W.colors
local Invite={}

local function round(gui,radius)
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,radius)
    corner.Parent=gui
end

local function center(label)
    label.TextXAlignment=Enum.TextXAlignment.Center
    return label
end

local function seat(parent,name,x,color)
    local frame=W.box(parent,name,x,35,62,62,C.ink)
    W.round(frame)
    W.stroke(frame,color,2)
    return frame
end

function Invite.new(player,remote)
    local gui=Instance.new("ScreenGui")
    gui.Name="NOVASideDuelInvite"
    gui.DisplayOrder=8
    gui.ResetOnSpawn=false
    gui.Enabled=false
    gui.Parent=player.PlayerGui

    local card=W.box(gui,"Invite",0,0,248,164,C.panel)
    card.AnchorPoint=Vector2.new(1,.5)
    card.Position=UDim2.new(1,-16,.45,0)
    round(card,15)
    W.stroke(card,C.line,1.5)
    local scale=Instance.new("UIScale")
    scale.Parent=card
    local function resize()
        scale.Scale=math.clamp(gui.AbsoluteSize.X/730,.70,1)
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()

    local title=W.text(card,"Title",16,8,160,21,"DIRECT DUEL",13,C.muted,Enum.Font.GothamBold)
    local nextOffer=W.button(card,"NextOpponent",179,7,54,24,"",false)
    nextOffer.TextSize=12
    round(nextOffer,6)
    local challenger=seat(card,"Challenger",42,C.blue)
    local avatar=Instance.new("ImageLabel")
    avatar.Name="Avatar"
    avatar.Size=UDim2.fromScale(1,1)
    avatar.BackgroundTransparency=1
    avatar.Visible=false
    avatar.ZIndex=4
    W.round(avatar)
    avatar.Parent=challenger
    local fallback=center(W.text(challenger,"Initial",0,0,62,62,"?",23,C.blue,Enum.Font.GothamBlack))
    avatar:GetPropertyChangedSignal("Image"):Connect(function() fallback.Visible=avatar.Image=="" end)
    center(W.text(card,"Versus",107,47,34,36,"VS",17,C.white,Enum.Font.GothamBlack))
    local open=seat(card,"OpenSeat",144,C.purple)
    local dots={}
    for i=1,3 do
        local dot=W.box(open,"Dot"..i,8+i*10,28,6,6,C.white)
        W.round(dot)
        dots[i]=dot
    end
    local name=center(W.text(card,"WaitingPlayer",14,100,220,19,"",14,C.white,Enum.Font.GothamBold))
    local join=W.button(card,"Join",16,124,216,30,"Join",true)
    join.BackgroundColor3=C.mint
    join.TextColor3=C.ink
    round(join,8)
    nextOffer.NextSelectionDown=join

    local available=false
    local offers={}
    local selected,pending,failed
    local function draw()
        gui.Enabled=available and player:GetAttribute("LobbyPlayReady")==true and selected~=nil
        if not gui.Enabled then return end
        local offer=offers[selected]
        title.Text=offer.party and "PARTY GAMES 1V1" or "DIRECT DUEL"
        local opponent=Players:GetPlayerByUserId(offer.userId)
        local displayName=opponent and opponent.DisplayName or "Player"
        name.Text=displayName
        fallback.Text=string.upper(displayName:sub(1,1):match("%a") or "?")
        Portrait.set(avatar,offer.userId>0 and offer.userId or nil)
        nextOffer.Visible=#offers>1
        nextOffer.Text=("%d/%d  ›"):format(selected,#offers)
        nextOffer.Interactable=pending==nil
        join.NextSelectionUp=nextOffer.Visible and nextOffer or nil
        join.Interactable=pending==nil
        join.Text=pending and "Joining…" or failed==offer.userId and "Try again" or "Join"
    end

    local function refresh()
        local previous=selected and offers[selected].userId
        offers={}
        local match
        for station=1,4 do
            local attribute="Station"..station
            local userId=remote:GetAttribute(attribute)
            if type(userId)=="number" and userId~=player.UserId then
                table.insert(offers,{station=station,userId=userId,party=remote:GetAttribute(attribute.."Party")==true})
                if userId==previous then match=#offers end
            end
        end
        selected=match or (#offers>0 and 1 or nil)
        if not match then failed=nil end
        draw()
    end

    nextOffer.Activated:Connect(function()
        if not gui.Enabled or pending or #offers<2 then return end
        selected=selected%#offers+1
        failed=nil
        draw()
    end)
    join.Activated:Connect(function()
        if not gui.Enabled or pending or not selected then return end
        local offer=offers[selected]
        pending=offer
        draw()
        local ok,accepted=pcall(function()
            return remote:InvokeServer(offer.station,offer.userId)
        end)
        if pending~=offer then return end
        if ok and accepted then return end
        pending=nil
        failed=offer.userId
        refresh()
    end)
    remote.AttributeChanged:Connect(refresh)
    player:GetAttributeChangedSignal("LobbyPlayReady"):Connect(draw)
    Players.PlayerAdded:Connect(draw)
    Run.RenderStepped:Connect(function()
        if not gui.Enabled then return end
        local t=os.clock()
        local reduced=player:GetAttribute("ReducedEffects")==true
        for i,dot in dots do
            local lift=reduced and 0 or math.max(0,math.sin((t-i*.12)*7))*7
            dot.Position=UDim2.fromOffset(8+i*10,28-lift)
        end
    end)
    refresh()

    return function(value)
        available=value
        if not value then pending,failed=nil,nil end
        draw()
    end
end

return Invite
