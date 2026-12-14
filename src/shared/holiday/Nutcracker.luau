-- Nutcracker: gold uniform braid that marches to a drumbeat. Everything moves in crisp steps.
local function beat(t,rate) local b=t*rate;local f=b%1;return math.floor(b)+math.min(1,f*3)^2 end
return {key="nutcracker",name="Nutcracker",rarity="Rare",color="c01f2e",length=3.2,fps=10,
    sheets={art="rbxassetid://84924257109214",extra="rbxassetid://137388688353270",card="rbxassetid://109512841430472"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},soldier={"extra",768,0,256,1,1},shell={"extra",768,256,256,1,1},button={"extra",768,512,256,1,1}},
    pieces={
        skin={"Wooden Captain","A lacquered toy captain who rolls his eyes, blinks and snaps his jaw twice a loop."},
        bullet={"Cracked Walnut","A walnut that splits along its seam to show a golden kernel, then claps shut."},
        tracer={"Drill March","Gold uniform braid that marches in step, throwing off walnut shells on the beat."},
        card={"Opening Night","Toy soldiers march on stage between velvet curtains while footlights swell."},
    },
    skin=function(k)
        local foot=k:glow("ffbf6b");k:body()
        return function(t,w,h) k.put(foot,w/2,h*1.02,w*1.8,h*1.1,0,.42+.07*math.sin(t*2)) end
    end,
    tracer=function(k)
        local n,m=k:count(11,5),k:count(6,2);local shine=k:glow("ffbf4a");local cords,bars,studs,shells={},{},{},{}
        for i=1,2 do cords[i]=k:box("e0a427",true) end
        for i=1,n do bars[i]=k:box(i%2==0 and "c01f2e" or "1d3f94",true) end
        for i=1,n do studs[i]=k:sprite("button") end
        for i=1,m do shells[i]=k:sprite("shell") end
        return function(t,w,h)
            k.put(shine,w*.72,h/2,w*.9,h*2.4,0,.22)
            local step=beat(t,3.2)
            for i,f in cords do k.line(f,w*.04,h/2+(i*2-3)*h*.10,w,h/2+(i*2-3)*h*.46,math.max(1,h*.09),1) end
            for i=1,n do
                local u=((i+step*.5)%n)/n;local span=h*(.92-.72*u)
                k.put(bars[i],w*(1-u),h/2,h*.17,span,0,1-u^4);k.put(studs[i],w*(1-u),h/2,h*(.34-.2*u),nil,0,1-u^4)
            end
            for i,f in shells do
                local phase=(t*1.6+i/m)%1;local side=i%2*2-1
                k.put(f,w*(.9-.75*((i*.37)%1))-phase*h*.6,h/2+side*h*(.3+1.1*phase-.9*phase*phase),h*.5,nil,t*260*side+i*40,1-phase^2)
            end
        end
    end,
    card=function(k)
        local pools,men={},{}
        for i=1,2 do pools[i]=k:glow("ffcf8a") end
        for i=1,6 do men[i]=k:sprite("soldier") end
        return function(t,w,h)
            local _,_,z=k.art(0,0,w,h);local b=beat(t,2);local hop=math.sin((t*2%1)*math.pi)
            for i,f in pools do k.put(f,w*(i==1 and .2 or .8),h*.78,w*.42,h*.8,0,.30+.10*math.sin(t*2.2+i)) end
            for i,f in men do
                local side=i<=3 and -1 or 1;local rank=(i-1)%3
                local x=512+side*(250+rank*92);local up=(rank+math.floor(b))%2==0 and hop or 0
                local px,py=k.art(x,276-rank*5-up*14,w,h)
                k.put(f,px,py,(206-rank*10)*z,nil,side*up*5,1)
            end
        end
    end,
}
