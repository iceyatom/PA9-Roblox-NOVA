-- Northbound Express: the shot lays its own track, with steam rolling back over the sleepers.
return {key="northbound",name="Northbound Express",rarity="Rare",color="d99a3a",length=3.4,fps=12,
    sheets={art="rbxassetid://116451858698505",extra="rbxassetid://89888850114131",card="rbxassetid://132094272085055"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},engine={"extra",768,0,256,1,1},coach={"extra",768,256,256,1,1},tie={"extra",768,512,256,1,1}},
    pieces={
        skin={"Engine No. 25","The nose of a black iron locomotive. Its valve wheel spins, its rods pump and its headlamp burns."},
        bullet={"Drive Wheel","A red-spoked drive wheel rolling under a brass connecting rod."},
        tracer={"Night Rails","Iron rails and timber sleepers laid at full speed beneath a roll of steam."},
        card={"Midnight Departure","A lamplit train crosses the snowfields, trailing steam past your nameplate."},
    },
    skin=function(k)
        local lamp=k:glow("ffdf9a");local puffs={}
        for i=1,4 do puffs[i]=k:glow("b9c8e6") end
        return function(t,w,h)
            k.put(lamp,w/2,h*.41,w*.95,nil,0,.34+.12*math.sin(t*9.4))
            for i,f in puffs do local a=(t*.7+i/4)%1;k.put(f,w*(i%2==0 and .12 or .88),h*(.1-.45*a),w*(.2+.4*a),nil,0,.34*math.sin(a*math.pi)) end
        end
    end,
    tracer=function(k)
        local n,s=k:count(12,6),k:count(8,3);local ties,rails,steam={},{},{}
        local beam=k:glow("ffd98c")
        for i=1,n do ties[i]=k:sprite("tie") end
        for i=1,4 do rails[i]=k:box(i<=2 and "39465e" or "b7c6e4") end
        for i=1,s do steam[i]=k:glow("cdd9f2") end
        return function(t,w,h)
            for i,f in ties do local u=((i+t*5)%n)/n;k.put(f,w*(1-u),h/2,h*(.95-.45*u),h*(1.15-.6*u),0,math.min(1,(1-u)*2.5)) end
            for i,f in rails do local side=i%2*2-1;local lift=i>2 and -h*.03 or 0;k.line(f,0,h/2+side*h*.13+lift,w,h/2+side*h*.31+lift,h*(i>2 and .04 or .11),1) end
            k.put(beam,w-h*.1,h/2,h*2.6,h*1.8,0,.45)
            for i,f in steam do
                local u=(t*.8+i/s)%1
                k.put(f,w*(1-u),h*(.25-.75*u)+math.sin(u*9+i)*h*.12,h*(.7+1.7*u),h*(.6+1.2*u),0,.42*math.sin(u*math.pi))
            end
        end
    end,
    card=function(k)
        local steam,snow={},{};local beam=k:glow("ffd98c");local cars={}
        for i=1,3 do cars[i]=k:sprite(i==1 and "engine" or "coach") end
        for i=1,9 do steam[i]=k:glow("c3d0ee") end
        for i=1,16 do snow[i]=k:box("dfe8ff",true) end
        return function(t,w,h)
            local run=(t*.085)%1;local head=-150+run*1750
            for i,f in cars do
                local x,y,z=k.art(head-(i-1)*178-(i>1 and 14 or 0),303+math.sin(t*14+i)*1.2,w,h)
                k.put(f,x,y,238*z,nil,0,1)
            end
            local bx,by,z=k.art(head+215,287,w,h);k.put(beam,bx,by,330*z,130*z,0,.5)
            for i,f in steam do
                local a=(t*.55+i/9)%1;local x,y=k.art(head+60-a*330,243-a*85+math.sin(a*8+i)*8,w,h)
                k.put(f,x,y,(50+120*a)*z,(44+90*a)*z,0,.5*math.sin(a*math.pi))
            end
            for i,f in snow do local a=(t*.11*(1+i%3*.35)+i*.317)%1;k.put(f,((i*.618-t*.03)%1)*w,a*h,h*(.010+.008*(i%3)),nil,0,.7) end
        end
    end,
}
