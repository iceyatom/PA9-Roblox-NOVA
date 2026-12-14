-- Snow Globe: little glass worlds drift off the shot, each with its own flurry inside.
return {key="snow_globe",name="Snow Globe",rarity="Rare",color="b59cff",length=3,fps=8,
    sheets={art="rbxassetid://91862951882574",extra="rbxassetid://83294533242426",card="rbxassetid://80270828108787"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},orb={"extra",768,0,256,1,1},flake={"extra",768,256,128,1,1}},
    pieces={
        skin={"Village Under Glass","A glass block holding a tiny lamplit village and a blizzard that never settles."},
        bullet={"Shaken Globe","One decorated fir in a glass ball, freshly shaken."},
        tracer={"Glass Drift","A string of shrinking glass orbs with snow whirling inside each one."},
        card={"Snowed-In Village","Pastel cottages at dusk while the whole sky turns in a slow swirl of snow."},
    },
    skin=function(k)
        local dusk=k:glow("c9a8ff");k:body()
        return function(t,w,h) k.put(dusk,w/2,h/2,w*1.85,nil,0,.42+.08*math.sin(t*1.6)) end
    end,
    tracer=function(k)
        local n=k:count(6,3);local per=k:count(3,1);local haze,orbs,flakes={},{},{}
        for i=1,n do haze[i]=k:glow(i%2==0 and "ff9fc4" or "a58cff") end
        for i=1,n*per do flakes[i]=k:sprite("flake") end
        for i=1,n do orbs[i]=k:sprite("orb") end
        return function(t,w,h)
            for i,f in orbs do
                local u=(i-.15)/n*.96;local size=h*(1.25-.85*u)
                local x,y=w*(1-u),h/2+math.sin(t*2.2+i*1.3)*h*.16*(.4+u)
                k.put(f,x,y,size,nil,math.sin(t+i)*14,1-.35*u);k.put(haze[i],x,y,size*1.9,nil,0,.30-.12*u)
                for j=1,per do
                    local a=t*3.4+j*6.283/per+i;k.put(flakes[(i-1)*per+j],x+math.cos(a)*size*.27,y+math.sin(a*1.3)*size*.25,size*.22,nil,t*80+j*40,1-.3*u)
                end
            end
        end
    end,
    card=function(k)
        local warm,flakes={},{}
        for i=1,2 do warm[i]=k:glow("ffd98a") end
        for i=1,34 do flakes[i]=i%4==0 and k:sprite("flake") or k:box("f6f0ff",true) end
        return function(t,w,h)
            for i,f in warm do local x,y,z=k.art(i==1 and 130 or 890,345,w,h);k.put(f,x,y,330*z,200*z,0,.22+.06*math.sin(t*1.8+i*2)) end
            for i,f in flakes do
                -- Wide flat orbits: the sky turns as one body, like water in a shaken globe.
                local r=.15+.85*((i*.618)%1);local a=t*(.55-.28*r)+i*2.399
                local depth=.5+.5*math.sin(a);local size=h*(i%4==0 and .05 or .016)*(.6+.8*depth)
                k.put(f,w/2+math.cos(a)*w*.54*r,h*(.45+.10*math.sin(i*1.7))+math.sin(a)*h*.40*r,size,nil,t*30+i*20,.35+.6*depth)
            end
        end
    end,
}
