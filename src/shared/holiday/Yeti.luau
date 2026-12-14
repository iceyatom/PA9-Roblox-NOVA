-- Abominable: a blizzard with something in it. Claw marks tear through the snow behind the shot.
local function scatter(i) return math.sin(i*12.9898)*437.585%1 end
local function roar(c) return c>.19 and c<.69 and math.sin((c-.19)/.5*math.pi)^.6 or 0 end
return {key="yeti",name="Abominable",rarity="Legendary",color="8fd0ff",length=4.4,fps=10,
    sheets={art="rbxassetid://85566890397486",extra="rbxassetid://125912513470269",card="rbxassetid://130061656520746"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},claw={"extra",768,0,256,1,1},tuft={"extra",768,256,128,1,1}},
    pieces={
        skin={"Roar of the Peak","A horned yeti in thousands of strands of ice-blue fur. When he roars his eyes flare and the blizzard shakes."},
        bullet={"Thing in the Fur","A ball of fur that stares straight ahead, and sometimes blinks."},
        tracer={"Claw Storm","Screaming snow ripped open by glowing claw marks, shedding tufts of fur."},
        card={"Whiteout","He is standing right there. A second pair of eyes opens in the rocks while the storm blows through."},
    },
    skin=function(k)
        local far,near=k:glow("3f7bff"),k:glow("7fe6ff");local waves={}
        for i=1,2 do waves[i]=k:ring("bff4ff",2) end
        k:body()
        local eyes,breath,snow={},{},{}
        for i=1,2 do eyes[i]=k:glow("7ff4ff") end
        for i=1,7 do breath[i]=k:glow("e6f6ff") end
        for i=1,16 do snow[i]=k:box("f4fbff",true) end
        return function(t,w,h,c)
            local r=roar(c)
            k.put(far,w/2,h/2,w*2.3,nil,0,.46+.12*r);k.put(near,w/2,h/2,w*(1.6+.25*r),nil,0,.34+.36*r)
            for i,f in waves do local a=math.clamp((c-.22-(i-1)*.12)*2.6,0,1);k.put(f,w/2,h*.6,w*(.7+1.25*a),nil,0,a>0 and a<1 and (1-a)^1.3*.8 or 0) end
            for i,f in eyes do k.put(f,w*(i==1 and .385 or .615),h*.435,w*(.22+.20*r),nil,0,.24+.42*r) end
            for i,f in breath do
                local a=math.clamp((c-.20-i*.035)*2.1,0,1);local side=(i-4)/4
                k.put(f,w*(.5+side*.62*a),h*(.66+.30*a-.1*a*a),w*(.14+.52*a),w*(.12+.40*a),0,a>0 and (1-a)*.62 or 0)
            end
            for i,f in snow do
                local a=(t*(.8+.25*(i%4))+scatter(i+40))%1
                k.put(f,w*(1.35-1.7*a),h*(scatter(i)*1.3-.15)+a*h*.28,w*(.10+.05*(i%3)),w*.014+.5,-12,math.sin(a*math.pi)*.8)
            end
        end
    end,
    bullet=function(k)
        local far,near=k:glow("3f7bff"),k:glow("8fe9ff");k:body();local eyes={}
        for i=1,2 do eyes[i]=k:glow("7ff4ff") end
        return function(t,w,h,c)
            k.put(far,w/2,h/2,w*2.1,nil,0,.55);k.put(near,w/2,h/2,w*1.6,nil,0,.42+.08*math.sin(t*4))
            local open=c>.66 and c<.84 and .1 or 1
            for i,f in eyes do k.put(f,w*(i==1 and .365 or .635),h*.455,w*.34,nil,0,open*(.48+.14*math.sin(t*8))) end
        end
    end,
    tracer=function(k)
        local mist,wind,light,claws,tufts={},{},{},{},{}
        for i=1,k:count(7,3) do mist[i]=k:glow(i%3==0 and "3f7bff" or i%3==1 and "9fdcff" or "e2f4ff") end
        for i=1,k:count(30,8) do wind[i]=k:box(i%3==0 and "8fd8ff" or "f6fcff",true) end
        for i=1,k:count(4,2) do light[i]=k:glow("4fe0ff");claws[i]=k:sprite("claw") end
        for i=1,k:count(6,1) do tufts[i]=k:sprite("tuft") end
        return function(t,w,h)
            for i,f in mist do
                local a=(t*.9+i/#mist)%1
                k.put(f,w*(1-a),h/2+math.sin(a*9+i*2)*h*.35*a,w*(.20+.28*a),h*(1.5+1.8*a),0,.40*math.sin(a*math.pi)^.6)
            end
            for i,f in wind do
                local a=(t*(1.7+.35*(i%4))+scatter(i))%1;local spin=i*2.399+a*6
                -- Wind corkscrews around the line of flight and opens out behind it.
                k.put(f,w*(1-a),h/2+math.sin(spin)*h*(.18+.85*a),w*(.05+.07*(i%3)/2),math.max(1,h*.045),math.cos(spin)*-9,math.sin(a*math.pi)*(.55+.4*math.cos(spin)))
            end
            for i,f in claws do
                local n=#claws;local life=(t*1.25+i/n)%1;local u=(i-.55)/n*.9
                local cut=math.min(1,life*7);local fade=(1-life)^1.4;local lean=i%2==0 and 38 or -38
                local size=h*(2.35-.9*u)
                k.put(light[i],w*(1-u),h/2,size*1.5*cut,size*1.25,lean,fade*.75);k.put(f,w*(1-u),h/2,size*cut,size*.82,lean,fade)
            end
            for i,f in tufts do local a=(t*.5+i*.382)%1;k.put(f,w*(1-a),h/2+math.sin(i*2.7)*h*1.1*a+a*a*h*.5,h*.55*(1-.4*a),nil,t*90*(i%2*2-1)+i*50,(1-a)*.9) end
        end
    end,
    card=function(k)
        local mist,eyes,hidden,slits,breath,snow={},{},{},{},{},{}
        for i=1,2 do hidden[i]=k:glow("7ff4ff");slits[i]=k:box("e9ffff",true) end
        for i=1,2 do eyes[i]=k:glow("7ff4ff") end
        for i=1,5 do breath[i]=k:glow("eaf6ff") end
        for i=1,6 do mist[i]=k:glow(i%2==0 and "a9cdf7" or "dcedff") end
        local light,claw=k:glow("4fe0ff"),k:sprite("claw")
        for i=1,42 do snow[i]=k:box("f6fbff",true) end
        return function(t,w,h)
            local gust=.5+.5*math.sin(t*.8)*math.sin(t*.37+1);local stare=math.max(0,math.sin(t*.9))^3
            for i,f in eyes do local x,y,z=k.art(i==1 and 895 or 938,257,w,h);k.put(f,x,y,(64+70*stare)*z,nil,0,.55+.45*stare) end
            -- The other one watches from the crags, and only sometimes.
            local watch=math.clamp(math.sin(t*.55+2)*4-2.2,0,1);local lid=math.sin(t*3.1)>.97 and .15 or 1
            for i=1,2 do local x,y,z=k.art(i==1 and 196 or 222,262,w,h);k.put(hidden[i],x,y,60*z,nil,0,watch*.8*lid);k.put(slits[i],x,y,13*z,7*z*lid,i==1 and 14 or -14,watch) end
            for i,f in breath do local a=(t*.4+i/5)%1;local x,y,z=k.art(905-a*150,300-a*26,w,h);k.put(f,x,y,(34+120*a)*z,(28+80*a)*z,0,.42*math.sin(a*math.pi)) end
            for i,f in mist do
                local a=(t*(.05+.02*gust)+i/6)%1;k.put(f,w*(1.25-1.5*a),h*(.86+.07*math.sin(t*.5+i*2)),w*.52,h*(.50+.2*gust),0,.30*math.sin(a*math.pi))
            end
            local strike=(t*.19)%1;local cut=math.clamp(strike*26,0,1);local fade=math.clamp(1-(strike-.04)*5,0,1)
            local x,y,z=k.art(330,250,w,h);k.put(light,x,y,470*z*cut,360*z,-34,fade*.55);k.put(claw,x,y,300*z*cut,270*z,-34,fade*.9)
            for i,f in snow do
                local speed=(.35+.22*(i%4))*(.8+.35*gust);local a=(t*speed+scatter(i+90))%1;local near=i%4==0
                k.put(f,w*(1.1-1.2*a),(h*scatter(i)*1.2-h*.1+a*h*(.16+.12*gust)),h*(near and .13 or .05),h*(near and .020 or .012),-10-6*gust,(near and .85 or .6)*math.min(1,a*8)*math.min(1,(1-a)*8))
            end
        end
    end,
}
