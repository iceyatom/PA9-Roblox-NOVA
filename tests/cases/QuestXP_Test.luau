-- Studio-only, in-memory profiles. Compare the advertised amount with replicated lifetime XP.
return function(t)
    local shared=game.ReplicatedStorage.NOVA
    local server=game.ServerScriptService.NOVA
    local Q=require(shared.Quests)
    local I=require(shared.Inventory)
    local P=require(shared.Progression)
    local Inventory=require(server.InventoryService)
    local Progression=require(server.ProgressionService)
    for _,boost in {false,true} do
        t.test("Quest payouts with Double XP "..tostring(boost),function()
            local attrs=Instance.new("Folder")
            local player={Parent=game.Players,UserId=42}
            function player:SetAttribute(k,v) attrs:SetAttribute(k,v) end
            function player:FindFirstChild(k) return attrs:FindFirstChild(k) end
            local stats=Instance.new("Folder",attrs)
            stats.Name="leaderstats"
            local data=I.new()
            local now=os.time()
            Q.roll(data.quests,now)
            data.quests.daily.list={{id="d_win1",progress=1,claimed=false}}
            data.quests.weekly.list={{id="w_play20",progress=20,claimed=false}}
            data.stats.matchesPlayed=20
            data.stats.wins=5
            data.stats.losses=15
            data.stats.maps.test={name="Test",matches=20,wins=5,losses=15,draws=0}
            data.stats.flawlessWins=1
            if boost then
                I.grant(data,"token_xp_15",1)
                assert(I.useToken(data,"token_xp_15",now))
            end
            local record={data=data,version=1,statsQueue={},questPaid=0}
            local inventory=setmetatable({records={[player]=record},changed={FireClient=function() end}},Inventory)
            local progression=setmetatable({records={[player]={data=P.new(),version=1}}},Progression)
            inventory.questXP=function(p,amount) return progression:grant(p,amount,"Quest rewards") end
            local function request(key)
                record.lastRequest=nil
                return inventory:request(player,"claimQuest",key)
            end
            local view=Q.view(data.quests,data.stats,now,data.owned)
            for _,row in {view.daily.list[1],view.weekly.list[1],view.career[1],view.expert[1]} do
                assert(row.complete,row.key)
                assert(inventory:boostActive(player,"xp")==boost)
                local before=attrs:GetAttribute("TotalXP") or 0
                local response=request(row.key)
                assert(response.ok,response.message)
                assert(response.quest.xp==row.xp)
                assert(attrs:GetAttribute("TotalXP")-before==row.xp,row.key)
                assert(not request(row.key).ok)
                inventory:publish(player)
                assert(attrs:GetAttribute("TotalXP")==before+row.xp)
            end
            -- A reset can settle an expired daily alongside a separate career claim.
            local before=attrs:GetAttribute("TotalXP")
            record.data.quests.daily.period-=1
            record.data.quests.daily.list={{id="d_win1",progress=1,claimed=false}}
            local claim=request("career:c_wins:1")
            assert(claim.ok,claim.message)
            assert(record.data.quests.autoXP==250)
            assert(attrs:GetAttribute("TotalXP")==before+250+claim.quest.xp)
            assert(not request("career:c_wins:1").ok)
            assert(attrs:GetAttribute("TotalXP")==before+250+claim.quest.xp)
            local win=progression:award(player,true,inventory:boostActive(player,"xp"))
            assert(win==P.WinXP*(boost and 2 or 1))
            attrs:Destroy()
        end)
    end
end
