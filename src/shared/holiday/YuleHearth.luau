-- Yule Hearth: the shot burns. Flame tongues lean back, embers rise and cool as they go.
return {key="yule_hearth",name="Yule Hearth",rarity="Epic",color="ff7a1f",length=3.8,fps=12,
    sheets={art="rbxassetid://106550749397201",extra="rbxassetid://97582890879760",card="rbxassetid://129622920385150"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},tongue={"extra",0,768,128,8,8}},
    pieces={
        skin={"Fieldstone Fireplace","A log fire roaring in a stone hearth. The light flickers over every rock around it."},
        bullet={"Live Coal","A breathing ember with molten light moving under a cracked black crust."},
        tracer={"Chimney Fire","Licking flames that lean back from the shot and throw off cooling embers."},
        card={"Fireside","A dark stone room lit by one fireplace, with live flames and embers drifting across."},
    },
    skin=function(k)
        local heat,floor=k:glow("ff8a2b"),k:glow("ff4d12");k:body();local sparks={}
        for i=1,7 do sparks[i]=k:box(i%2==0 and "ffd36b" or "ff8c32",true) end
        return function(t,w,h)
            local flick=.5+.25*math.sin(t*11)+.25*math.sin(t*17.3+1)
            k.put(heat,w/2,h*.62,w*2.1,nil,0,.40+.16*flick);k.put(floor,w/2,h*.98,w*1.7,h*.9,0,.45+.2*flick)
            for i,f in sparks do
                local a=(t*.55+i*.618)%1
                k.put(f,w*(.5+.34*math.sin(i*2.4))+math.sin(a*7+i)*w*.07,h*(.62-1.0*a),w*.032*(1-.6*a)+1,nil,45,math.min(1,(1-a)*1.8)*(.6+.4*math.sin(t*20+i*3)))
            end
        end
    end,
    bullet=function(k)
        local heat=k:glow("ff6a1c");k:body()
        return function(t,w,h) k.put(heat,w/2,h/2,w*(1.75+.15*math.sin(t*4.7)),nil,0,.66+.16*math.sin(t*4.7)) end
    end,
    tracer=function(k)
        local n,m=k:count(11,5),k:count(13,3);local glows,tongues,embers={},{},{}
        for i=1,3 do glows[i]=k:glow(i==1 and "ffb03b" or i==2 and "ff6a1c" or "c02a08") end
        for i=n,1,-1 do tongues[i]=k:sprite("tongue") end
        for i=1,m do embers[i]=k:box("ffc45c",true) end
        return function(t,w,h)
            for i,f in glows do k.put(f,w*(1-(i-.6)*.27),h*.45,w*.62,h*(3.3-.6*i),0,.50-.10*i+.06*math.sin(t*13+i)) end
            for i,f in tongues do
                local u=(i-.7)/n;local size=h*(1.9-1.25*u)
                k:frame(f,"tongue",t*15+i*3)
                k.put(f,w*(1-u)-size*.16,h*.5-size*(.16+.06*math.sin(t*8+i*1.9)),size*.95,size*1.1,-62-10*math.sin(t*6+i),1-.55*u)
            end
            for i,f in embers do
                local a=(t*(.7+.2*(i%3))+i*.618)%1
                k.tint(f,a<.35 and "fff0b0" or a<.65 and "ff9d35" or "c8360f")
                k.put(f,w*(1-a*.95),h*(.5-1.5*a*(.4+.6*((i*.377)%1)))+math.sin(a*10+i)*h*.18,h*(.17-.11*a),nil,45,(1-a)^.7)
            end
        end
    end,
    card=function(k)
        local room,flames,embers={},{},{}
        for i=1,3 do room[i]=k:glow(i==1 and "ff8a2b" or i==2 and "ff5a14" or "ffc46b") end
        for i=1,7 do flames[i]=k:sprite("tongue") end
        for i=1,20 do embers[i]=k:box("ffb04a",true) end
        return function(t,w,h)
            local flick=.5+.25*math.sin(t*9)+.25*math.sin(t*14.7+1);local x,y,z=k.art(855,330,w,h)
            for i,f in flames do
                local lane=(i-4)/3;local size=(250-95*math.abs(lane)+16*math.sin(t*5+i*2))*z
                k:frame(f,"tongue",t*13+i*3);k.put(f,x+lane*88*z,y+52*z-size*.42,size*.92,size,lane*7+3*math.sin(t*3+i),.92)
            end
            k.put(room[1],x,y-30*z,(820+90*flick)*z,(620+60*flick)*z,0,.26+.12*flick)
            k.put(room[2],x,y+70*z,(620+60*flick)*z,220*z,0,.34+.14*flick);k.put(room[3],x,y,300*z,260*z,0,.26+.16*flick)
            for i,f in embers do
                local a=(t*.12*(1+i%3*.4)+i*.618)%1
                k.tint(f,a<.4 and "ffd98a" or a<.7 and "ff9435" or "a8320f")
                k.put(f,x-a*w*(.25+.6*((i*.377)%1))+math.sin(a*9+i)*w*.02,y-a*h*(.35+.5*((i*.271)%1)),h*(.028-.016*a),nil,45,math.sin(math.min(1,a*1.15)*math.pi)*(.65+.35*math.sin(t*15+i*2)))
            end
        end
    end,
}
