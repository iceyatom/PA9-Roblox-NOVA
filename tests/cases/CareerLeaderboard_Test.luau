return function(t)
    local Leaderboard=require(game.ServerScriptService.NOVA.CareerLeaderboard)
    local function make()
        local board=Instance.new("Part")
        local gui=Instance.new("SurfaceGui"); gui.Name="Rankings"; gui.Parent=board
        for i=1,10 do
            local row=Instance.new("Frame");row.Name="Row"..i;row.Parent=gui
            for _,name in {"Rank","PlayerName","Score"} do
                local label=Instance.new("TextLabel");label.Name=name;label.Parent=row
            end
        end
        local status=Instance.new("TextLabel"); status.Name="Status"; status.Parent=gui
        return setmetatable({board=board,best={},names={},global={},pending={},saving={},ready=true},Leaderboard),gui
    end
    t.test("career leaderboard shows ten descending unique personal bests",function()
        local service,gui=make()
        for uid=1,12 do
            table.insert(service.global,{uid=uid,score=uid*10})
            service.names[uid]="Player"..uid
        end
        service.best[1]=125; service.best[12]=1
        service:render()
        assert(gui.Row1.PlayerName.Text=="Player1" and gui.Row1.Score.Text=="125")
        assert(gui.Row2.PlayerName.Text=="Player12" and gui.Row2.Score.Text=="120")
        assert(gui.Row10.PlayerName.Text=="Player4")
        service.board:Destroy()
    end)
    t.test("career persistence preserves higher existing scores and clears saved pending work",function()
        local service=make()
        local saved=90
        service.store={UpdateAsync=function(_,key,transform)
            assert(key=="42")
            saved=transform(saved)
            return saved
        end}
        service.best[42]=12; service.pending[42]=12
        service:persist(42)
        assert(saved==90 and service.best[42]==90 and service.pending[42]==nil)
        service.pending[42]=100; service:persist(42)
        assert(saved==100 and service.best[42]==100)
        service.board:Destroy()
    end)
end
