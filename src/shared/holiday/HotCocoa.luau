-- Hot Cocoa: chocolate drips along the line of flight while steam lifts off them.
return {key="hot_cocoa",name="Hot Cocoa",rarity="Uncommon",color="8a4b28",length=2.8,fps=5,
    sheets={art="rbxassetid://102158228547286",card="rbxassetid://130277355117612"},
    cells={skin={"art",0,0,256,4,8},bullet={"art",0,512,192,4,8},drip={"art",768,512,256,1,1},mallow={"art",768,768,256,1,1}},
    pieces={
        skin={"Full Mug","A square stoneware mug from above. The cream slowly stirs itself and the marshmallows bob."},
        bullet={"Whipped Dollop","A turning swirl of whipped cream dusted with cocoa."},
        tracer={"Steaming Pour","A pour of hot chocolate with one stray marshmallow and steam curling up."},
        card={"Corner Cafe","A cup of cocoa on blue linen with cinnamon sticks, marshmallows and rising steam."},
    },
    tracer=function(k)
        local n,s=k:count(8,4),k:count(6,2);local steam,drips={},{}
        for i=1,s do steam[i]=k:glow("f6ead9") end
        for i=1,n do drips[i]=k:sprite("drip") end
        local stray=k:sprite("mallow")
        return function(t,w,h)
            for i,f in drips do
                local u=((i-1)/n+t*.16)%1;local size=h*(1.05-.8*u)
                k.put(f,w*(1-u),h/2+math.sin(u*6)*h*.08,math.max(size*1.5,w/n*1.25),size,0,math.min(1,(1-u)*3))
            end
            local u=.34+.08*math.sin(t*1.7);k.put(stray,w*(1-u),h*.42,h*.62,nil,t*60,1)
            for i,f in steam do
                local age=(t*.45+i/s)%1;local at=(i-.5)/s*.8
                k.put(f,w*(1-at)-age*h*.8,h*.4-age*h*1.5+math.sin(age*7+i)*h*.12,h*(.6+1.3*age),h*(.9+1.2*age),20,.30*math.sin(age*math.pi))
            end
        end
    end,
    card=function(k)
        local steam={}
        for i=1,7 do steam[i]=k:glow("f2eadf") end
        return function(t,w,h)
            local x,y,z=k.art(865,250,w,h)
            for i,f in steam do
                local age=(t*.16+i/7)%1
                k.put(f,x+math.sin(age*5+i*2)*34*z,y-age*190*z,(70+130*age)*z,(110+120*age)*z,math.sin(age*4+i)*18,.32*math.sin(age*math.pi))
            end
        end
    end,
}
