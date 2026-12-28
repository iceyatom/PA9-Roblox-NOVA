-- Native pixel art keeps the trophy crisp at either card aspect ratio.
local W=require(script.Parent.Widgets)
local C=W.colors
local palette={h="fffed2",y="ffe268",o="ffaf27",s="e87027",r="a7354a",d="4a183e",p="743071"}
local trophy={
    "....dddddddddddddddd....",
    "....dhhhhhhhhhhhhhhd....",
    ".ddddyyyyyyyyyyyyoodddd.",
    "dhyydhyoyyyyyyyyoosdyood",
    "dyd.dhyoyyhyyhyyoosd.dod",
    "dod.dhyoyyhhhhyyossd.dod",
    ".dyd.dyyyyhhhyyooosddod.",
    "..dyd.dyyyyhyyoossddod..",
    "...doodoyyyyyyoosddsd...",
    "....ddddooooooossddd....",
    ".......dsssooossd.......",
    "........ddsssrdd........",
    "..........dysd..........",
    "..........dysd..........",
    ".........dhyosd.........",
    "........dhyyyoosd.......",
    "......dddddddddddd......",
    "......dpppppppprrd......",
    ".....ddpdhyyyydrrdd.....",
    ".....dppdoooosdrrrd.....",
    ".....dddddddddddddd.....",
}
local Art={}
function Art.cup(parent,x,y,size)
    local icon=W.box(parent,"Trophy",x,y,size,size,nil,4)
    for row,line in trophy do
        local i=1
        while i<=#line do
            local color=line:sub(i,i)
            local j=i+1
            while line:sub(j,j)==color do j+=1 end
            if palette[color] then
                local pixel=W.box(icon,"Pixel",0,0,0,0,W.rgb(palette[color]))
                pixel.Position=UDim2.fromScale((i-1)/24,row/24)
                pixel.Size=UDim2.new((j-i)/24,.5,1/24,.5)
            end
            i=j
        end
    end
    return icon
end

function Art.banner(button,image,shade)
    -- The trophy is centered at 47% of the source height. Keep the entire
    -- group in frame while leaving the live text outside the bright center.
    local clip=Instance.new("CanvasGroup")
    clip.Name="Illustration"
    clip.BackgroundTransparency=1
    clip.Size=UDim2.fromScale(1,1)
    clip.ZIndex=2
    clip.Parent=button
    button.UICorner:Clone().Parent=clip
    image.Parent=clip
    image.ScaleType=Enum.ScaleType.Stretch
    image.AnchorPoint=Vector2.new(.5,.47)
    local fade=shade.UIGradient
    fade.Rotation=0
    local function mask(left,right,edge)
        return NumberSequence.new({
            NumberSequenceKeypoint.new(0,.12),
            NumberSequenceKeypoint.new(left-.11,.23),
            NumberSequenceKeypoint.new(left,1),
            NumberSequenceKeypoint.new(right,1),
            NumberSequenceKeypoint.new(right+(1-right)*.32,edge+.07),
            NumberSequenceKeypoint.new(1,edge),
        })
    end
    local wide=mask(.35,.634,.12)
    local narrow=mask(.61,.925,.55)
    local prize=Instance.new("ImageLabel")
    prize.Name="Crate"
    prize.BackgroundTransparency=1
    prize.Image=require(game.ReplicatedStorage.NOVA.SeasonOne).icon
    prize.Size=UDim2.fromOffset(66,66)
    prize.Position=UDim2.new(1,-282,.5,-33)
    prize.ScaleType=Enum.ScaleType.Fit
    prize.Parent=button
    prize.ZIndex=4
    local reward=W.text(button,"Prize",0,0,204,30,require(game.ReplicatedStorage.NOVA.Config).TournamentPrize.." Season 1 crates",19,W.rgb("ffdf79"),Enum.Font.GothamBlack)
    reward.Position=UDim2.new(1,-209,.5,-10)
    reward.ZIndex=4
    local tag=W.text(button,"Tag",0,0,182,20,"WINNER GETS",13,C.white,Enum.Font.GothamBold)
    tag.ZIndex=4
    tag.Position=UDim2.new(1,-208,.5,-24)
    return function(portrait)
        image.Size=UDim2.fromScale(portrait and 1.63 or 1,portrait and 1.63 or 1.90)
        image.Position=UDim2.fromScale(portrait and .742 or .5,.5)
        fade.Transparency=portrait and narrow or wide
        prize.Visible=not portrait
        tag.Visible=not portrait
        reward.Position=portrait and UDim2.fromOffset(18,70) or UDim2.new(1,-209,.5,-6)
        reward.TextSize=portrait and 16 or 19
        button.Title.Position=UDim2.fromOffset(17,portrait and 10 or 22)
        button.Detail.Position=UDim2.fromOffset(18,portrait and 44 or 58)
        button.Arrow.Position=UDim2.new(1,-26,.5,-12)
    end
end
return Art
