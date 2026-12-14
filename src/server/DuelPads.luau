-- Both side pads share the central queue pad’s floor height.
local DuelPads={}
local function part(parent,name,size,cf,color,material)
    local p=Instance.new("Part")
    p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color
    p.Anchored=true; p.Material=material or Enum.Material.Metal
    p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth
    p.Parent=parent
    return p
end
local function make(lobby,name,id,offset,accent,base)
    local existing=lobby:FindFirstChild(name)
    if existing then return existing end
    local cf=CFrame.new(lobby.QueuePad.Position+Vector3.new(offset,-.58,0))
    local model=Instance.new("Model"); model.Name=name; model:SetAttribute("NOVAOwned",true)
    local function disc(name,diameter,height,y,color,material)
        local p=part(model,name,Vector3.new(height,diameter,diameter),cf*CFrame.new(0,y,0)*CFrame.Angles(0,0,math.pi/2),color,material)
        p.Shape=Enum.PartType.Cylinder
        return p
    end
    disc("Base",23,1,.5,Color3.fromHex("232b3d"))
    disc("Rim",20,1.08,.54,accent,Enum.Material.Neon).CanCollide=false
    disc(id.."Pad",18,1.16,.58,Color3.fromHex(base),Enum.Material.SmoothPlastic)
    local core=disc("Beacon",4,1.22,.61,accent,Enum.Material.Neon)
    core.CanCollide=false
    local glow=Instance.new("PointLight"); glow.Color=accent; glow.Brightness=1; glow.Range=24; glow.Parent=core
    for _,x in {-12,12} do
        part(model,"Pylon",Vector3.new(1.8,12,1.8),cf*CFrame.new(x,6,0),Color3.fromHex("232b3d"))
        local strip=part(model,"Signal",Vector3.new(.25,10,1.9),cf*CFrame.new(x-math.sign(x)*.8,6.5,0),accent,Enum.Material.Neon)
        strip.CanCollide=false; strip.Transparency=.4
    end
    local anchor=part(model,id.."Sign",Vector3.one,cf*CFrame.new(0,12,0),accent)
    anchor.Transparency=1; anchor.CanCollide=false; anchor.CanQuery=false
    model.Parent=lobby
    return model
end

function DuelPads.ensure(lobby)
    local retired=lobby:FindFirstChild("HighScorePractice")
    if retired and retired:GetAttribute("NOVAOwned") then retired:Destroy() end
    local bots=make(lobby,"BotPractice","Bot",-44,Color3.fromHex("248bff"),"10223c")
    local party=make(lobby,"PartyGames","Party",44,Color3.fromHex("ff51ca"),"371537")
    return bots,party
end
return DuelPads
