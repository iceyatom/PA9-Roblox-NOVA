local COLOR=Color3.fromHex("b989ff")
local COUNT=6
local Path={}
Path.__index=Path

local function segment(parent,size)
    local part=Instance.new("Part")
    part.Name="Hologram";part.Size=size;part.Anchored=true
    part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.CastShadow=false
    part.Material=Enum.Material.Neon;part.Color=COLOR;part.Transparency=1;part.Parent=parent
    return part
end

function Path.new()
    local folder=Instance.new("Folder")
    folder.Name="NOVAFirstMatchPath"
    local arrows={}
    for index=1,COUNT do
        arrows[index]={segment(folder,Vector3.new(.17,.08,1.2)),
            segment(folder,Vector3.new(.17,.08,1.05)),segment(folder,Vector3.new(.17,.08,1.05))}
    end
    local marker=Instance.new("BillboardGui")
    marker.Name="FirstMatchMarker";marker.Size=UDim2.fromOffset(166,40)
    marker.StudsOffsetWorldSpace=Vector3.new(0,4.6,0);marker.AlwaysOnTop=true
    marker.MaxDistance=150;marker.LightInfluence=0;marker.Parent=folder
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromHex("231447")
    label.TextColor3=Color3.fromHex("f1e7ff");label.Text="PLAY 1v1"
    label.TextSize=22;label.Font=Enum.Font.GothamBlack;label.Parent=marker
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,10);corner.Parent=label
    local stroke=Instance.new("UIStroke");stroke.Color=COLOR;stroke.Thickness=2
    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Parent=label
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include;ray.RespectCanCollide=true
    return setmetatable({folder=folder,arrows=arrows,marker=marker,ray=ray},Path)
end

function Path:hide()
    self.folder.Parent=nil
end

function Path:show(root,reduced,now)
    local lobby=workspace:FindFirstChild("NOVALobby")
    local pad=lobby and lobby:FindFirstChild("QueuePad")
    if not pad or not pad:IsA("BasePart") then self:hide();return end
    if self.floorLobby~=lobby then
        local floor=lobby:FindFirstChild("Floor")
        self.ray.FilterDescendantsInstances=floor and {floor,pad} or {lobby}
        self.floorLobby=lobby
    end
    self.folder.Parent=workspace
    self.marker.Adornee=pad
    local offset=pad.Position-root.Position
    local flat=Vector3.new(offset.X,0,offset.Z)
    local length=flat.Magnitude
    local direction=length>0 and flat.Unit or Vector3.zAxis
    local count=math.clamp(math.floor((length-3)/4),0,COUNT)
    for index,parts in self.arrows do
        local point=root.Position+direction*(4+(length-7)*(index-1)/math.max(1,count-1))
        local ground=index<=count and workspace:Raycast(point+Vector3.new(0,8,0),Vector3.new(0,-30,0),self.ray)
        local opacity=ground and (reduced and .25 or .16+.26*(1+math.sin(now*4-index*.8))/2) or 1
        for _,segmentPart in parts do segmentPart.Transparency=opacity end
        if not ground then continue end
        local at=ground.Position+Vector3.new(0,.19,0)
        local frame=CFrame.lookAt(at,at+direction)
        parts[1].CFrame=frame*CFrame.new(0,0,.14)
        parts[2].CFrame=frame*CFrame.new(-.32,0,-.26)*CFrame.Angles(0,-math.rad(43),0)
        parts[3].CFrame=frame*CFrame.new(.32,0,-.26)*CFrame.Angles(0,math.rad(43),0)
    end
end

return Path
