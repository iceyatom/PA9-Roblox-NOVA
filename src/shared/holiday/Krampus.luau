-- Krampus: fire with the light turned inside out. Black flames, burning rims, and iron dragging behind.
local function scatter(i) return math.sin(i*63.71)*731.93%1 end
local function snarl(c) return c>.19 and c<.69 and math.sin((c-.19)/.5*math.pi)^.7 or 0 end
return {key="krampus",name="Krampus",rarity="Cosmic",color="ff5a10",length=5.2,fps=9,
    sheets={art="rbxassetid://125748817140823",extra="rbxassetid://133581964935283",card="rbxassetid://134846192273544"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},link={"extra",768,0,128,1,1},flame={"extra",0,768,128,8,8}},
    pieces={
        skin={"Mask of the Wild Hunt","A horned demon mask of charred wood with molten cracks and a whipping tongue. Black fire burns around it and chains circle it."},
        bullet={"Unblinking Eye","A burning slit-pupiled eye that widens, and then blinks with lids of bark."},
        tracer={"Dragged to the Pit","Chains, black flame and molten claw ruts tear along behind the shot while embers scream upward."},
        card={"The Naughty List","He looms over cracked ground and dead trees as black fire climbs, chains swing and lightning shows his grin."},
    },
    skin=function(k)
        local pit,violet,maw=k:glow("ff3a0a"),k:glow("6a1fc9"),k:glow("ff8a1f");local back,links,halos,rings={},{},{},{}
        for i=1,2 do rings[i]=k:ring(i==1 and "ffb03a" or "ff3a0a",2) end
        for i=1,14 do halos[i]=k:glow(i%2==0 and "ff5a10" or "a3200a") end
        for i=1,14 do back[i]=k:sprite("flame") end
        for i=1,22 do links[i]=k:sprite("link") end
        k:body()
        local eyes,trails,throat,embers,front,near={},{},k:glow("ff7a1a"),{},{},{}
        for i=1,6 do trails[i]=k:glow(i%3==0 and "ff5a10" or "ffd23a") end
        for i=1,2 do eyes[i]=k:glow("ffd23a") end
        for i=1,22 do near[i]=k:sprite("link") end
        for i=1,5 do front[i]=k:sprite("flame") end
        for i=1,20 do embers[i]=k:glow(i%4==0 and "fff0a0" or i%4==1 and "ff3a0a" or "ff9a2a") end
        return function(t,w,h,c)
            local s=snarl(c)
            k.put(violet,w/2,h*.36,w*2.5,nil,0,.50);k.put(pit,w/2,h*.72,w*(2.3+.4*s),nil,0,.52+.28*s);k.put(maw,w/2,h*.62,w*(1.5+.5*s),nil,0,.28+.45*s)
            for i,f in rings do local a=math.clamp((c-.20-(i-1)*.09)*2,0,1);k.put(f,w/2,h*.6,w*(.8+1.35*a),nil,0,a>0 and a<1 and (1-a)^1.5 or 0) end
            for i,f in back do
                -- A crown of inverted fire: it leans outward and leaps when he snarls.
                local u=(i-1)/13;local a=math.rad(-200+220*u);local reach=.50+.03*math.sin(t*3+i*2);local size=w*(.62+.14*math.sin(t*4.3+i*1.7)+.20*s)
                local x,y=w/2+math.cos(a)*w*reach,h*.54+math.sin(a)*h*reach
                k:frame(f,"flame",t*12+i*3);k.put(halos[i],x,y-size*.12,size*1.15,size*1.35,0,.40+.22*s);k.put(f,x,y-size*.22,size*.82,size*1.15,math.cos(a)*32+math.sin(t*2+i)*6,1)
            end
            for i=1,22 do
                -- One chain, one tilted loop: the far half is drawn behind the mask, the near half in front.
                local a=i/22*6.283+t*.8;local far=math.sin(a)<0;local x,y=w/2+math.cos(a)*w*.86,h*.57+math.sin(a)*h*.27+math.cos(a)*h*.13
                local turn=math.deg(math.atan2(math.cos(a)*.27-math.sin(a)*.13,-math.sin(a)*.86));local size=w*(.17+.035*math.sin(a))
                k.put(links[i],x,y,size,size*(i%2==0 and 1 or .42),turn,far and 1 or 0);k.put(near[i],x,y,size,size*(i%2==0 and 1 or .42),turn,far and 0 or 1)
            end
            local open=c>.80 and c<.92 and .15 or 1
            for i,f in eyes do local side=i*2-3;k.put(f,w*(.5+side*.117),h*(.435-.01*s),w*(.22+.20*s),w*(.15+.11*s),side*17,open*(.30+.38*s)) end
            for i,f in trails do local side=i%2*2-1;local j=math.ceil(i/2);k.put(f,w*(.5-side*(.117+.085*j)),h*(.425-.045*j+.012*math.sin(t*9+j)),w*(.22-.04*j),w*(.085-.014*j),-side*24,(.30+.55*s)*(1-.2*j)*open) end
            k.put(throat,w/2,h*.71,w*(.34+.45*s),nil,0,.15+.60*s)
            for i,f in front do local size=w*(.27+.05*math.sin(t*5+i*2)+.06*s)*(i==3 and .7 or 1);k:frame(f,"flame",t*13+i*2.5);k.put(f,w*(.02+.24*(i-1)),h*1.06-size*.30,size*.75,size,math.sin(t*3+i)*7,1) end
            for i,f in embers do
                local a=(t*(.5+.2*(i%3))+scatter(i))%1;local side=scatter(i+30)-.5
                k.put(f,w*(.5+side*(1.1+.7*a))+math.sin(a*9+i)*w*.07,h*(1.02-1.55*a),w*(.10-.07*a)*(1+.5*s),nil,0,math.min(1,a*8)*(1-a)*(.6+.4*math.sin(t*19+i*2.3)))
            end
        end
    end,
    bullet=function(k)
        local pit,violet=k:glow("ff3a0a"),k:glow("6a1fc9");local fire={}
        for i=1,9 do fire[i]=k:sprite("flame") end
        k:body();local glare,streak=k:glow("ffc23a"),k:glow("ff8a2a")
        return function(t,w,h,c)
            local s=snarl(c);local open=c>.74 and c<.92 and .1 or 1
            k.put(violet,w/2,h/2,w*2.5,nil,0,.52);k.put(pit,w/2,h/2,w*(1.9+.4*s),nil,0,.70+.25*s)
            for i,f in fire do local a=math.rad(-190+200*(i-1)/8);local size=w*(.60+.12*math.sin(t*5+i*2)+.2*s);k:frame(f,"flame",t*13+i*2);k.put(f,w/2+math.cos(a)*w*.42,h/2+math.sin(a)*h*.42-size*.20,size*.8,size*1.1,math.cos(a)*36,1) end
            k.put(glare,w/2,h/2,w*(.55+.45*s),nil,0,open*(.16+.34*s));k.put(streak,w/2,h/2,w*(1.7+.8*s),h*.10,0,open*(.35+.5*s))
        end
    end,
    tracer=function(k)
        local n=k:count(13,6);local halos,fire,links,ruts,melt,hot,embers,smoke={},{},{},{},{},{},{},{}
        for i=1,k:count(5,2) do smoke[i]=k:glow(i%2==0 and "5a1bb0" or "ff3a0a") end
        for i=1,n do halos[i]=k:glow(i%2==0 and "ff6a14" or "c2260a") end
        for i=1,n*3 do melt[i]=k:glow("ff5a10") end
        for i=1,n*3 do ruts[i]=k:box("ff8a1f") end
        for i=1,n*3 do hot[i]=k:box("fff0b0") end
        for i=n,1,-1 do fire[i]=k:sprite("flame") end
        for i=1,k:count(26,7) do links[i]=k:sprite("link") end
        for i=1,k:count(22,4) do embers[i]=k:glow(i%4==0 and "fff0a0" or i%4==1 and "ff3a0a" or "ff9a2a") end
        local eyeglow=k:glow("ffc23a")
        return function(t,w,h)
            for i,f in smoke do local u=(i-.5)/#smoke;k.put(f,w*(1-u),h*.45,w*.46,h*(4.3-2*u),0,.46-.05*i) end
            for r=0,2 do
                -- Three claw ruts torn open behind the shot, still molten near it.
                local function y(u) local jag=math.sin(math.floor(u*n*2+t*9)*2.7+r*4)*h*.055;return h/2+(r-1)*h*(.14+.48*u^.7)+jag end
                for i=1,n do
                    local u,v=(i-1)/n,i/n;local q=r*n+i;local heat=(1-u)^1.1
                    k.line(melt[q],w*(1-u),y(u),w*(1-v),y(v),h*(.95*heat+.1),.60*heat);k.line(ruts[q],w*(1-u),y(u),w*(1-v),y(v),h*(.15*heat+.02),heat^.5*(1-u*.4));k.line(hot[q],w*(1-u),y(u),w*(1-v),y(v),h*.055*heat+.3,heat^1.6)
                end
            end
            for i,f in fire do
                local u=(i-.6)/n;local size=h*(2.35-1.35*u)*(1+.14*math.sin(t*7+i*2.1));k:frame(f,"flame",t*15+i*3)
                k.put(halos[i],w*(1-u)-size*.2,h*.42-size*.10,size*1.2,size*1.15,0,.52*(1-u*.7));k.put(f,w*(1-u)-size*.22,h*.5-size*.24,size*.80,size*1.08,-50-9*math.sin(t*5+i),1-u^2.4)
            end
            local per=math.floor(#links/2)
            for i,f in links do
                -- Two chains whip around the ruts. Alternate links turn edge-on, as real ones do.
                local strand=i<=per and 0 or 1;local u=(((i-1)%per)+(t*3.2)%1)/per;local a=u*9-t*7+strand*math.pi
                local x,y=w*(1-u*.98),h/2+math.sin(a)*h*(.25+.62*u);local slope=math.deg(math.atan2(-math.cos(a)*9*h*(.25+.62*u),w))
                local size=math.min(h*1.1,math.max(h*(.62-.16*u),w/per*1.12));k.put(f,x,y,size,size*(((i-1)%per)%2==0 and .74 or .30)*.8,slope,(.55+.45*math.cos(a))*(1-u^3))
            end
            for i,f in embers do local a=(t*(.8+.25*(i%3))+scatter(i))%1;k.put(f,w*(1-a),h*(.5-2.1*a*(.25+scatter(i+20)))+math.sin(a*11+i)*h*.22,h*(.46-.32*a),nil,0,(1-a)^.8*(.6+.4*math.sin(t*21+i*2))) end
            k.put(eyeglow,w-h*.2,h/2,h*(2.4+.3*math.sin(t*8)),nil,0,.55)
        end
    end,
    card=function(k)
        local sky,heat=k:glow("8a2cff"),{};local bolt,boltGlow={},{}
        for i=1,7 do boltGlow[i]=k:glow("b98cff") end
        for i=1,7 do bolt[i]=k:box("f6ecff") end
        for i=1,4 do heat[i]=k:glow(i%2==0 and "ff3a0a" or "ff7a1a") end
        local eyes,flares,throat={},{},k:glow("ff6a14")
        for i=1,2 do flares[i]=k:glow("ff8a1a");eyes[i]=k:glow("ffe04a") end
        local halos,fire,chains,imps,lids,embers={},{},{},{},{},{}
        for i=1,6 do imps[i]=k:glow("ffb02a");lids[i]=k:box("ffe98a",true) end
        for i=1,19 do halos[i]=k:glow(i%2==0 and "ff5a10" or "b3240a") end
        for i=1,19 do fire[i]=k:sprite("flame") end
        for i=1,24 do chains[i]=k:sprite("link") end
        for i=1,34 do embers[i]=k:glow(i%4==0 and "fff0a0" or i%4==1 and "ff3a0a" or "ff9a2a") end
        return function(t,w,h)
            local c=(t*.21)%1;local s=snarl(c);local x0,y0,z=k.art(870,274,w,h)
            -- Lightning: a double flash, and a new jagged path every time.
            local storm=(t*.16)%1;local strike=math.floor(t*.16);local flash=storm<.10 and (storm<.025 and 1 or storm<.045 and .15 or (1-(storm-.045)/.055)) or 0
            k.put(sky,w*(.30+.35*scatter(strike)),h*.05,w*1.1,h*1.9,0,.14+.50*flash)
            local px,py=w*(.22+.42*scatter(strike)),0
            for i,f in bolt do local x,y=px+(scatter(strike*9+i)-.5)*w*.07,h*i*.105;k.line(boltGlow[i],px,py,x,y,30*z,flash*.8);k.line(f,px,py,x,y,math.max(1,3.4*z),flash);px,py=x,y end
            for i,f in heat do local x,y=k.art(({120,390,650,870})[i],392,w,h);k.put(f,x,y,(390+50*math.sin(t*1.7+i*2))*z,(170+90*s)*z,0,.42+.20*s+.06*math.sin(t*2.6+i)) end
            local blink=math.sin(t*1.3)>.985 and .1 or 1
            for i=1,2 do local side=i*2-3;local ex=x0+side*39*z;local ey=y0-22*z;k.put(flares[i],ex,ey,(110+120*s)*z,(64+60*s)*z,side*17,blink*(.28+.40*s));k.put(eyes[i],ex,ey,(44+26*s)*z,(28+14*s)*z,side*17,blink*(.30+.40*s)) end
            k.put(throat,x0,y0+72*z,(110+190*s)*z,nil,0,.25+.60*s)
            for i=1,6 do
                -- Smaller things watch from between the trees.
                local pair=math.ceil(i/2);local show=math.clamp(math.sin(t*.5+pair*2.1)*5-2.8,0,1);local lid=math.sin(t*2.3+pair*4)>.96 and .1 or 1
                local x,y=k.art(({212,352,548})[pair]+(i%2==0 and 15 or 0),({300,318,322})[pair],w,h);k.put(imps[i],x,y,34*z,nil,0,show*.75*lid);k.put(lids[i],x,y,8*z,4.4*z*lid,i%2==0 and -16 or 16,show)
            end
            for i,f in fire do
                local u=(i-1)/18;local swell=1+.75*math.exp(-((u-.70)/.05)^2)+.55*math.exp(-((u-1)/.05)^2)+.65*math.exp(-((u-.06)/.10)^2)
                local size=(78+16*math.sin(t*3.6+i*2.3)+26*s)*swell*z;local x,y=k.art(u*1024,428,w,h)
                k:frame(f,"flame",t*11+i*3);k.put(halos[i],x,y-size*.36,size*1.05,size*1.2,0,.42+.18*s);k.put(f,x,y-size*.42,size*.86,size*1.12,math.sin(t*1.8+i)*7,1)
            end
            for i,f in chains do
                local right=i>12;local j=(i-1)%12;local swing=math.sin(t*1.5+(right and 1.4 or 0))*(.20+.06*s);local reach=j*25
                local bx,by=right and 1010 or 34,72;local a=math.pi/2+swing*(j/11)+(right and .42 or -.42)
                local x,y=k.art(bx+math.cos(a)*reach,by+math.sin(a)*reach,w,h);k.put(f,x,y,36*z,(j%2==0 and 30 or 12)*z,math.deg(a),1)
            end
            for i,f in embers do
                local a=(t*(.16+.07*(i%3))+scatter(i))%1;k.put(f,w*((scatter(i+40)-.10*a+math.sin(a*8+i)*.018)%1),h*(1.02-1.12*a),h*(.085-.055*a)*(1+.5*s),nil,0,math.min(1,a*9)*(1-a)^.8*(.6+.4*math.sin(t*15+i*2.1)))
            end
        end
    end,
}
