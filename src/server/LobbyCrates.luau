local Players=game:GetService("Players")
local LobbyCrates={}

function LobbyCrates.broadcast(lobby,event,inLobby)
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={lobby}
    ray.RespectCanCollide=true

    return function(player,receipts)
        if player.Parent~=Players or not inLobby(player) then return end
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local center=root.Position
        local _,yaw=root.CFrame:ToOrientation()
        local facing=CFrame.Angles(0,yaw,0)
        local spots={}
        for index in receipts do
            local radius=#receipts==1 and 4.5 or 7
            local angle=(index-(#receipts+1)/2)*43
            for _,turn in {0,180,90,-90} do
                local direction=(facing*CFrame.Angles(0,math.rad(angle+turn),0)).LookVector
                local offset=direction*radius
                if workspace:Raycast(center,offset,ray) then continue end
                local hit=workspace:Raycast(center+offset+Vector3.new(0,2,0),Vector3.new(0,-10,0),ray)
                if not hit or hit.Normal.Y<=.8 then continue end
                local free=true
                for _,spot in spots do
                    if (spot.Position-hit.Position).Magnitude<3.6 then free=false;break end
                end
                if free then
                    spots[index]=CFrame.lookAt(hit.Position,hit.Position+direction)
                    break
                end
            end
        end
        if not next(spots) then return end
        local display=table.create(#receipts)
        for index,receipt in receipts do
            -- Sparse arrays are not supported by remotes. A blocked slot keeps its reel index.
            display[index]={crateId=receipt.crateId,itemId=receipt.itemId,requestId=receipt.requestId,spot=spots[index]}
        end
        local start=workspace:GetServerTimeNow()+.15
        for _,viewer in Players:GetPlayers() do
            local viewerRoot=viewer.Character and viewer.Character:FindFirstChild("HumanoidRootPart")
            if viewerRoot and inLobby(viewer) and (viewerRoot.Position-center).Magnitude<=85 then
                event:FireClient(viewer,player.UserId,start,display)
            end
        end
    end
end

return LobbyCrates
