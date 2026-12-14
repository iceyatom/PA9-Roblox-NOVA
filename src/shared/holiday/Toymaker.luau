-- Toymaker: a working gear train on a live neon wire. Neighbors always turn opposite ways.
return {key="toymaker",name="Toymaker",rarity="Epic",color="ff5a4a",length=3.8,fps=14,
    sheets={art="rbxassetid://124434777091341",extra="rbxassetid://128005088854389",card="rbxassetid://99495063362363"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},gear={"extra",768,0,256,1,1},cog={"extra",768,256,256,1,1},
        rocket={"extra",768,512,256,1,1},block={"extra",768,768,256,1,1},car={"extra",0,768,256,1,1}},
    pieces={
        skin={"Wind-Up Works","Five painted tin gears that truly mesh, driven by a chrome key and backlit by flickering neon."},
        bullet={"Spinning Top","A striped tin top whirling around a neon ring."},
        tracer={"Gear Train","Interlocked gears rolling along a neon wire while pulses of current race ahead."},
        card={"Night Shift","Giant gears turn over a conveyor that never stops delivering toys."},
    },
    skin=function(k)
        local pink,blue=k:glow("ff3fa4"),k:glow("42e8ff");k:body();local sparks={}
        for i=1,6 do sparks[i]=k:box(i%2==0 and "ffe9a0" or "ff9fd6",true) end
        return function(t,w,h)
            local buzz=math.sin(t*31)>.93 and .4 or 1
            k.put(pink,w*.5,h*.08,w*1.7,h*1.1,0,.60*buzz);k.put(blue,w*.5,h*.94,w*1.7,h*1.1,0,.54+.08*math.sin(t*5))
            for i,f in sparks do
                local a=(t*1.3+i*.618)%1;local dir=i*2.4
                k.put(f,w*.80+math.cos(dir)*a*w*.42,h*.11+math.sin(dir)*a*h*.42+a*a*h*.3,w*.035*(1-a)+1,nil,45,(1-a)^1.5)
            end
        end
    end,
    bullet=function(k)
        local pink=k:glow("ff3fa4");k:body()
        return function(t,w,h) k.put(pink,w/2,h/2,w*1.7,nil,0,.60+.08*math.sin(t*9)) end
    end,
    tracer=function(k)
        local n,m=k:count(8,4),k:count(4,2);local halo=k:glow("ff3fa4");local wire=k:box("ff8ccb",true);local pulses,hot,gears={},{},{}
        for i=1,m do pulses[i]=k:glow(i%2==0 and "42e8ff" or "ffd166") end
        for i=1,n do gears[i]=k:sprite(i%2==0 and "cog" or "gear") end
        for i=1,m do hot[i]=k:box("ffffff",true) end
        return function(t,w,h)
            k.put(halo,w*.5,h/2,w*1.15,h*2.1,0,.40);k.line(wire,0,h/2,w,h/2,math.max(1,h*.10),.95)
            local x=w
            for i,f in gears do
                local u=(i-.5)/n;local size=math.min(h*1.7,math.max(h*(1.35-.8*u),w/n*(1.28-.45*u)))
                -- Gear and cog have 12 and 8 teeth, so the cog turns half again as fast.
                local spin=t*150*(i%2==0 and -1.5 or 1)
                k.put(f,w*(1-u),h/2+(i%2==0 and -1 or 1)*h*.13*(1-u),size,nil,spin,1-.45*u)
            end
            for i,f in pulses do local a=(t*1.5+i/m)%1;k.put(f,w*a,h/2,h*2.2,h*1.5,0,.85*math.sin(a*math.pi));k.put(hot[i],w*a,h/2,h*.75,h*.13,0,math.sin(a*math.pi)) end
        end
    end,
    card=function(k)
        local glows,gears,toys={},{},{};local names={"rocket","block","car"}
        for i=1,4 do glows[i]=k:glow(i%2==0 and "42e8ff" or "ff3fa4") end
        for i=1,6 do gears[i]=k:sprite(i%3==1 and "gear" or "cog") end
        for i=1,8 do toys[i]=k:sprite(names[i%3+1]) end
        local sign=k:glow("ffd166")
        -- center x, y, diameter, teeth ratio, direction; the pairs touch at their pitch circles.
        local layout={{95,235,230,1,1},{262,300,154,1.5,-1},{232,158,110,1.5,-1},{929,235,230,1,-1},{762,300,154,1.5,1},{792,158,110,1.5,1}}
        return function(t,w,h)
            for i,f in glows do
                local x,y,z=k.art(i<=2 and 150 or 874,i%2==0 and 330 or 190,w,h)
                k.put(f,x,y,(430+40*math.sin(t*1.3+i))*z,(250+20*math.sin(t*1.7+i))*z,0,(math.sin(t*23+i*9)>.96 and .10 or .30))
            end
            for i,f in gears do local g=layout[i];local x,y,z=k.art(g[1],g[2],w,h);k.put(f,x,y,g[3]*z,nil,t*32*g[4]*g[5]+i*11,1) end
            for i,f in toys do
                local a=(t*.06+i/8)%1;local x,y,z=k.art(-60+a*1144,352+math.abs(math.sin(t*6+i*2))*-4,w,h)
                k.put(f,x,y,88*z,nil,math.sin(t*6+i)*3,1)
            end
            local a=(t*.35)%1;local x,y,z=k.art(a*1024,398,w,h);k.put(sign,x,y,230*z,70*z,0,.6*math.sin(a*math.pi))
        end
    end,
}
