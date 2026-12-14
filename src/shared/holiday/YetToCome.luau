-- Yet to Come: time running out. Numerals count down from twelve and something follows the shot.
local function wrap(v) return (v+.5)%1-.5 end
return {key="yet_to_come",name="Yet to Come",rarity="Legendary",color="c6ff5a",length=4.4,fps=8,
    sheets={art="rbxassetid://109776811434763",extra="rbxassetid://127323061994014",card="rbxassetid://89150183346881"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},shade={"extra",768,0,256,1,1},numeral={"extra",0,768,128,8,12}},
    pieces={
        skin={"The Last Spirit","A hooded spectre scratched into black ink. Where its face should be, a glowing clock runs out, over and over."},
        bullet={"Stopped Watch","A cracked pocket watch whose hands refuse to stop."},
        tracer={"Final Countdown","Glowing numerals toll from twelve to one while a shade chases the shot."},
        card={"Midnight Visit","A moonlit graveyard where the tower clock tolls and spirits cross between the stones."},
    },
    skin=function(k)
        local pall,acid=k:glow("5c8f2c"),k:glow("c9ff5e");local toll={}
        for i=1,2 do toll[i]=k:ring("e6ffae",2) end
        local shades={}
        for i=1,3 do shades[i]=k:sprite("shade","d9ff9a") end
        k:body()
        local face,smoke,numerals=k:glow("dcff7d"),{},{}
        for i=1,6 do smoke[i]=k:glow("a9d977") end
        for i=1,12 do numerals[i]=k:sprite("numeral") ;k:frame(numerals[i],"numeral",(12-i)%12) end
        return function(t,w,h,c)
            local strike=math.max(0,1-math.min(c,1-c)*7)
            k.put(pall,w/2,h/2,w*2.4,nil,0,.50);k.put(acid,w/2,h*.45,w*(1.5+.35*strike),nil,0,.34+.42*strike);k.put(face,w/2,h*.40,w*(.46+.35*strike),nil,0,.20+.50*strike)
            for i,f in toll do local a=c*1.5-(i-1)*.16;k.put(f,w/2,h*.42,w*(.5+1.6*math.max(0,a)),nil,0,a>0 and a<1 and (1-a)^1.6*.85 or 0) end
            for i,f in shades do local a=(t*.33+i/3)%1;local side=i%2*2-1;k.put(f,w*(.5+side*.62*a),h*(.5-.34*a),w*(.8+.35*a),nil,side*14*a,math.sin(a*math.pi)*.55) end
            for i,f in smoke do local a=(t*.4+i/6)%1;k.put(f,w*(.5+.42*math.sin(i*2.1))+math.sin(a*6+i)*w*.10,h*(.95-1.35*a),w*(.16+.30*a),w*(.26+.42*a),math.sin(a*5+i)*20,.26*math.sin(a*math.pi)) end
            for i,f in numerals do
                -- The minute hand passes each hour in turn; that numeral burns brightest.
                local a=i/12;local near=math.max(0,1-math.abs(wrap(c-a))*6);local r=math.rad(a*360-90)
                k.put(f,w/2+math.cos(r)*w*.71,h/2+math.sin(r)*h*.71,w*(.17+.13*near),nil,0,.28+.72*math.max(near,strike))
            end
        end
    end,
    bullet=function(k)
        local pall,acid=k:glow("5c8f2c"),k:glow("d4ff6e");local toll=k:ring("e6ffae",2);k:body()
        local numerals={}
        for i=1,3 do numerals[i]=k:sprite("numeral") end
        return function(t,w,h,c)
            local strike=math.max(0,1-math.min(c,1-c)*7)
            k.put(pall,w/2,h/2,w*2.2,nil,0,.60);k.put(acid,w/2,h/2,w*(1.45+.35*strike),nil,0,.50+.35*strike);k.put(toll,w/2,h/2,w*(1+1.1*c),nil,0,(1-c)^2*.9)
            for i,f in numerals do local a=-t*1.4+i*2.094;k:frame(f,"numeral",i*4-t*1.2);k.put(f,w/2+math.cos(a)*w*.72,h/2+math.sin(a)*h*.72,w*.30,nil,0,.85) end
        end
    end,
    tracer=function(k)
        local fog,cuts,shades,halos,numerals,motes={},{},{},{},{},{}
        for i=1,k:count(9,3) do fog[i]=k:glow(i%3==0 and "35521f" or i%3==1 and "9ccf55" or "e9ffc4") end
        for i=1,k:count(18,5) do cuts[i]=k:box(i%4==0 and "d4ff6e" or "ece9d6") end
        for i=1,k:count(5,1) do shades[i]=k:sprite("shade","e4ffb4") end
        local n=k:count(12,5)
        for i=1,n do halos[i]=k:glow("c9ff5e") end
        for i=1,n do numerals[i]=k:sprite("numeral",nil,true) end
        for i=1,k:count(8,2) do motes[i]=k:glow("efffcf") end
        return function(t,w,h)
            for i,f in fog do local a=(t*.5+i/#fog)%1;k.put(f,w*(1-a),h/2+math.sin(a*7+i*2)*h*.5*a,w*(.20+.22*a),h*(1.6+1.5*a),0,.36*math.sin(a*math.pi)^.7) end
            -- Engraver's cuts: parallel strokes, never curved.
            for i,f in cuts do local u=(i*.618)%1;local a=(t*1.1+u)%1;k.put(f,w*(1-a),h/2+(((i*.377)%1)-.5)*h*(.5+1.5*a),h*(.5+.5*(i%3)),math.max(1,h*.05),-24,(1-a)*.8) end
            local chase=(t*.45)%1
            for i,f in shades do
                -- Five prints of one spirit, each a moment behind the last.
                local a=math.clamp(chase*1.5-(i-1)*.065,0,1);local size=h*(2.7-.16*i)
                k.put(f,w*(.04+.80*a),h/2-h*.12*math.sin(a*6),size,nil,8*math.sin(a*5),a>0 and a<1 and math.sin(a*math.pi)*(.78-.14*i) or 0)
            end
            local tick=t*2.4;local move=tick%1;local slide=math.floor(tick)+math.min(1,move*5)^2
            for i,f in numerals do
                local u=((i-.5+slide)%n)/n;local hit=(1-move)^3
                local index=math.floor((i-.5+slide)%n)
                k:frame(f,"numeral",index);local x,y=w*(1-u*.96),h/2+(index%2*2-1)*h*.16*u
                local size=h*(1.25-.45*u)*(1+.22*hit)
                k.put(halos[i],x,y,size*2.1,nil,0,(.36+.34*hit)*(1-u^2));k.put(f,x,y,size,nil,0,1-u^2.2)
            end
            for i,f in motes do local a=(t*.6+i*.618)%1;k.put(f,w*(1-a),h*(.6-1.7*a*((i*.377)%1))+math.sin(a*9+i)*h*.2,h*.34*(1-a)+1,nil,0,math.sin(a*math.pi)) end
        end
    end,
    card=function(k)
        local moon=k:glow("f0f5d8");local toll={}
        for i=1,4 do toll[i]=k:ring("d9ff8a",1.6) end
        local lamp,dial=k:glow("c9ff5e"),k:box("cdf46a",true);local hands={}
        for i=1,2 do hands[i]=k:box("0b0f0f",true) end
        local auras,spirits={},{}
        for i=1,3 do auras[i]=k:glow("b4f04f");spirits[i]=k:sprite("shade","f1ffd2") end
        local numerals,fog,motes={},{},{}
        for i=1,4 do numerals[i]=k:sprite("numeral") end
        for i=1,9 do fog[i]=k:glow(i%3==0 and "93b36a" or "c8d3b8") end
        for i=1,9 do motes[i]=k:glow("dfff9c") end
        return function(t,w,h)
            local beat=(t*.22)%1;local strike=(1-beat)^6
            local mx,my,z=k.art(317,148,w,h);k.put(moon,mx,my,(250+14*math.sin(t*.7))*z,nil,0,.34)
            local cx,cy=k.art(957,225,w,h);k.put(lamp,cx,cy,(190+170*strike)*z,nil,0,.48+.40*strike);k.put(dial,cx,cy,58*z,nil,0,1)
            for i,f in hands do local a=math.rad(i==1 and t*79 or t*6.6)-math.pi/2;local reach=(i==1 and 24 or 15)*z;k.line(f,cx,cy,cx+math.cos(a)*reach,cy+math.sin(a)*reach,(i==1 and 4 or 6)*z,1) end
            for i,f in toll do local a=beat*1.7-(i-1)*.13;k.put(f,cx,cy,(60+900*math.max(0,a))*z,nil,0,a>0 and a<1 and (1-a)^2*.75 or 0) end
            for i,f in numerals do local a=beat*1.7-(i-1)*.20;k:frame(f,"numeral",math.floor(t*.22)+i-1);k.put(f,cx-(34+a*150+i*14)*z,cy-(a*70-i*9)*z,62*z,nil,-10+i*4,a>0 and a<1 and math.sin(a*math.pi) or 0) end
            for i,f in spirits do
                -- They rise from the stones, cross a little ground, and are gone.
                local a=(t*.085+i/3)%1;local from=({120,300,735})[i];local dir=i==3 and -1 or 1
                local x,y=k.art(from+dir*a*190,338-math.sin(a*math.pi)*74+math.sin(t*1.7+i)*5,w,h);local show=math.sin(a*math.pi)^1.4
                k.put(auras[i],x,y,250*z,290*z,0,.40*show);k.put(f,x,y,(118+30*a)*z,nil,dir*5*math.sin(t*.9+i),.88*show)
            end
            for i,f in fog do local a=(t*(.028+.008*(i%3))+i*.618)%1;k.put(f,w*(1.3-1.6*a),h*(.84+.10*math.sin(i*2.1+t*.3)),w*(.34+.10*(i%3)),h*.42,0,.26*math.sin(a*math.pi)) end
            for i,f in motes do local a=(t*.10+i*.618)%1;k.put(f,w*((i*.377)%1)+math.sin(t*.6+i)*w*.02,h*(1-a*.8),h*.08,nil,0,math.sin(a*math.pi)*(.5+.5*math.sin(t*3+i*2))) end
        end
    end,
}
