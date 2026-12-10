-- Small hint card shown while walking around the 3D lobby.
local W=require(script.Parent.Widgets)
local C=W.colors
local LobbyHud={}
function LobbyHud.new(playerGui,mobile)
    local gui=Instance.new("ScreenGui")
    gui.Name="NOVALobby"
    gui.ResetOnSpawn=false
    gui.DisplayOrder=5
    gui.Parent=playerGui
    local card=W.box(gui,"Card",0,0,500,107,C.panel)
    card.AnchorPoint=Vector2.new(0.5,1)
    card.Position=UDim2.new(0.5,0,1,-24)
    card.BackgroundTransparency=0.08
    W.stroke(card,C.line)
    W.box(card,"Signal",0,0,4,107,C.purple)
    W.text(card,"Kicker",20,10,460,20,"NOVA LOBBY",14,C.purple)
    W.text(card,"Title",20,30,460,30,"Choose your challenge",24,C.white,Enum.Font.GothamBlack)
    W.text(card,"Detail",20,60,460,37,"Purple: 1v1\nMint: High Score Practice",14,C.muted).TextTruncate=Enum.TextTruncate.None
    if mobile then
        local scale=Instance.new("UIScale")
        scale.Parent=card
        card.Position=UDim2.new(.5,0,1,-14)
        local function resize()
            scale.Scale=math.clamp((gui.AbsoluteSize.X-80)/500,.1,.70)
        end
        gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
        resize()
    end
    return gui
end
return LobbyHud
