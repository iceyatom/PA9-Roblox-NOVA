-- Cathedral Glass: a strip of leaded triangles lit from behind, breaking apart at the tail.
local jewels={"ff4964","ffb52e","35c98a","2f7bff","a35cff","ff7a3d","22b8e6"}
return {key="cathedral_glass",name="Cathedral Glass",rarity="Epic",color="5b7cff",length=3.8,fps=12,
    sheets={art="rbxassetid://105309677038733",extra="rbxassetid://121977758373552",card="rbxassetid://96690102120478"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},pane={"extra",768,0,256,1,1}},
    pieces={
        skin={"Star of the East","A leaded window of a star over a sleeping town. Daylight travels from pane to pane through the night sky."},
        bullet={"Rose Window","Twelve jeweled petals with light circling behind the glass."},
        tracer={"Broken Light","A ribbon of leaded panes that flashes in sequence, then splits into drifting shards."},
        card={"The Nave","Two lancet windows pour moving beams of colored light and dust across dark stone."},
    },
    skin=function(k)
        local cast={}
        for i=1,4 do cast[i]=k:glow(jewels[i+1]) end
        k:body()
        return function(t,w,h)
            for i,f in cast do
                local a=-t*1.2+i*1.571
                k.put(f,w/2+math.cos(a)*w*.40,h/2+math.sin(a)*h*.40,w*1.45,nil,0,.55)
            end
        end
    end,
    bullet=function(k)
        local cast={}
        for i=1,3 do cast[i]=k:glow(jewels[i*2]) end
        k:body()
        return function(t,w,h) for i,f in cast do local a=t*2+i*2.094;k.put(f,w/2+math.cos(a)*w*.38,h/2+math.sin(a)*h*.38,w*1.4,nil,0,.55) end end
    end,
    tracer=function(k)
        local n=k:count(15,6);local light,panes={},{}
        for i=1,n do light[i]=k:glow(jewels[i%7+1]) end
        for i=1,n do panes[i]=k:sprite("pane",jewels[i%7+1]) end
        return function(t,w,h)
            for i,f in panes do
                local u=(i-.6)/n;local up=i%2==0
                local loose=math.max(0,(u-.45)/.55)^2
                local flash=math.max(0,math.cos((t*1.4-u*1.6)*6.283))^3
                local size=math.max(h*(1.25-.65*u),w/n*1.45*(1-.35*u))
                local x=w*(1-u)-loose*h*.2
                local y=h/2+(up and -1 or 1)*(h*.04+loose*h*.75)+math.sin(t*2+i)*h*.15*loose
                k.put(f,x,y,size,nil,(up and 0 or 180)+loose*(math.sin(i*3)*150+t*40*(up and 1 or -1)),(.62+.38*flash)*(1-.5*u))
                k.put(light[i],x,y,size*(1.9+flash),nil,0,(.22+.42*flash)*(1-.6*u))
            end
        end
    end,
    card=function(k)
        local beams,dust={},{}
        for i=1,8 do beams[i]=k:glow(jewels[(i*3)%7+1]) end
        for i=1,18 do dust[i]=k:box("ffeec2",true) end
        return function(t,w,h)
            for i,f in beams do
                local left=i<=4;local lane=(i-1)%4
                local x,y,z=k.art(left and 128 or 896,(150+lane*52),w,h)
                local reach=(430+60*math.sin(t*.5+i))*z
                k.put(f,x+(left and 1 or -1)*reach*.42,y+reach*.16,reach,(70+18*math.sin(t*.7+i*2))*z,left and 20 or -20,.20+.16*math.sin(t*.9+i*1.3)^2)
            end
            for i,f in dust do
                local a=(t*.045*(1+i%3*.5)+i*.618)%1
                k.put(f,w*(.16+.68*((i*.377)%1))+math.sin(t*.4+i)*w*.02,h*(1-a),h*(.010+.008*(i%3)),nil,0,math.sin(a*math.pi)*(.35+.3*math.sin(t*1.6+i*2)))
            end
        end
    end,
}
