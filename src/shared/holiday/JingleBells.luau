-- Jingle Bells: visible sound. Each bell that passes sends out a thin gold ring.
return {key="jingle_bells",name="Jingle Bells",rarity="Rare",color="dfa23a",length=3.2,fps=12,
    sheets={art="rbxassetid://134328170367336",extra="rbxassetid://126935633520187",card="rbxassetid://137011529816158"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},bell={"extra",768,0,256,1,1},note={"extra",768,256,128,1,1}},
    pieces={
        skin={"Deco Carillon","Three engraved sleigh bells swing from a champagne bar over a black enamel sunburst."},
        bullet={"Ballroom Bell","A single bell tolling inside a notched enamel dial."},
        tracer={"Ringing Line","Swinging bells that send gold sound rings rippling off the line of flight."},
        card={"Grand Ballroom","Black and bottle-green deco fans with rings of sound expanding from two ringing bells."},
    },
    skin=function(k)
        local warm=k:glow("ffcf7a");k:body();local rings={}
        for i=1,2 do rings[i]=k:ring("f0d296",1.5) end
        return function(t,w,h)
            k.put(warm,w/2,h*.55,w*1.75,nil,0,.36+.07*math.sin(t*4))
            for i,f in rings do local a=(t*.8+i*.5)%1;k.put(f,w/2,h*.5,w*(.9+.75*a),nil,0,.55*(1-a)^1.5) end
        end
    end,
    tracer=function(k)
        local n,m=k:count(5,2),k:count(3,0);local line=k:box("e6c88a",true);local waves,bells,notes={},{},{}
        for i=1,n*2 do waves[i]=k:ring("f0c766",1.4) end
        for i=1,n do bells[i]=k:sprite("bell") end
        for i=1,m do notes[i]=k:sprite("note") end
        return function(t,w,h)
            k.line(line,w*.05,h*.22,w,h*.22,math.max(1,h*.05),.8)
            for i,f in bells do
                local u=(i-.35)/n;local x=w*(1-u);local size=h*(1.05-.6*u)
                k.put(f,x,h*.22+size*.36,size,nil,math.sin(t*9+i*1.7)*24,1-.3*u)
                for j=1,2 do
                    local a=(t*1.5+i*.21+j*.5)%1
                    k.put(waves[(i-1)*2+j],x,h*.22+size*.4,size*(.8+2.1*a),nil,0,(1-a)^2*.75)
                end
            end
            for i,f in notes do
                local a=(t*.8+i/m)%1;k.put(f,w*(.85-.28*i)-a*h*.6,h*.1-a*h*1.5,h*.5,nil,math.sin(a*8)*20,math.sin(a*math.pi))
            end
        end
    end,
    card=function(k)
        local rings,bells,warm={},{},{}
        for i=1,2 do warm[i]=k:glow("ffcf7a") end
        for i=1,10 do rings[i]=k:ring("f0d296",1.2) end
        for i=1,2 do bells[i]=k:sprite("bell") end
        return function(t,w,h)
            for i,f in bells do
                local x,y,z=k.art(i==1 and 140 or 884,210,w,h)
                k.put(f,x,y,190*z,nil,math.sin(t*5+i*math.pi/2)*18,1);k.put(warm[i],x,y,420*z,nil,0,.30+.10*math.sin(t*5+i))
                for j=1,5 do local a=(t*.45+j/5)%1;k.put(rings[(i-1)*5+j],x,y,(150+620*a)*z,nil,0,(1-a)^1.6*.6) end
            end
        end
    end,
}
