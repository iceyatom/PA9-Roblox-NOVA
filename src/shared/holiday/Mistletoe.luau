-- Mistletoe: painted leaves come off in pairs and flutter down.
return {key="mistletoe",name="Mistletoe",rarity="Uncommon",color="93ad62",length=2.8,fps=6,
    sheets={art="rbxassetid://78337622258420",card="rbxassetid://136121607388801"},
    cells={skin={"art",0,0,256,4,8},bullet={"art",0,512,192,4,8},leaf={"art",768,512,256,1,1},berry={"art",768,768,256,1,1}},
    pieces={
        skin={"Doorway Sprig","A watercolor sprig tied with red ribbon, swaying on a sheet of old botanical paper."},
        bullet={"White Berries","Three white berries on a rosette of painted leaves."},
        tracer={"Falling Leaves","Pairs of inked leaves and loose berries that flutter away from the shot."},
        card={"Botanical Plate","Sprigs of mistletoe painted over dark green paper, dropping the odd leaf."},
    },
    tracer=function(k)
        local pairs_=k:count(5,2);local stem,leaves,berries={},{},{}
        for i=1,6 do stem[i]=k:box("6f8a49",true) end
        for i=1,pairs_*2 do leaves[i]=k:sprite("leaf") end
        for i=1,pairs_ do berries[i]=k:sprite("berry") end
        return function(t,w,h)
            for i,f in stem do k.line(f,w*(1-(i-1)/6),h/2+math.sin((i-1)*.8)*h*.06,w*(1-i/6),h/2+math.sin(i*.8)*h*.06,h*(.13-.015*i),1-i*.1) end
            for i,f in leaves do
                local side=i%2*2-1;local u=(math.ceil(i/2)-.45)/pairs_;local loose=u*u
                local flutter=math.sin(t*3+i*1.9)
                k.put(f,w*(1-u)-h*.45,h/2+side*h*(.34+.5*loose)+flutter*h*.22*u,h*(1.15-.35*u),nil,180-side*(32+18*flutter*u),1-.45*loose)
            end
            for i,f in berries do local u=(i-.45)/pairs_;k.put(f,w*(1-u),h/2+math.sin(t*2+i)*h*.06,h*(.42-.14*u),nil,0,1) end
        end
    end,
    card=function(k)
        local falling={}
        for i=1,4 do falling[i]=k:sprite("leaf") end
        return function(t,w,h)
            for i,f in falling do
                local y=(t*.09+i*.27)%1;local side=i%2==0 and .17 or .80
                k.put(f,w*side+math.sin(t*.9+i*2)*h*.22,(y*1.3-.12)*h,h*.17,nil,math.sin(t*1.3+i)*50+i*70,math.min(1,(1-y)*4)*.9)
            end
        end
    end,
}
