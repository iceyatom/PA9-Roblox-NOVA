-- Saint Nicholas: gold in motion. The sleigh is a real passenger: it passes behind him, then in front.
local function scatter(i) return math.sin(i*78.233)*437.585%1 end
local gifts={"gift1","gift2","gift3"}
return {key="saint_nicholas",name="Saint Nicholas",rarity="Cosmic",color="ffc244",length=5,fps=9,
    sheets={art="rbxassetid://82713523429402",extra="rbxassetid://78280715723949",card="rbxassetid://109215971540752"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},sleigh={"extra",768,0,256,1,1},
        gift1={"extra",768,256,128,1,1},gift2={"extra",896,256,128,1,1},gift3={"extra",768,384,128,1,1},glint={"extra",896,384,128,1,1}},
    pieces={
        skin={"Father Christmas","His beard rolls like the tide, constellations shine in his velvet hat, and he winks. His sleigh circles him, trailing gold and presents."},
        bullet={"The Belt Buckle","Red velvet, black leather and a star that flashes on solid gold."},
        tracer={"Sleigh Run","The sleigh itself, racing after the shot on a river of braided gold with presents tumbling out behind."},
        card={"One Night Only","He crosses a golden moon above the sleeping rooftops, and every chimney gets a present."},
    },
    skin=function(k)
        local deep,warm=k:glow("ff2f3f"),k:glow("ffb733");local rays,backTrail,frontTrail,backGifts,frontGifts={},{},{},{},{}
        for i=1,14 do rays[i]=k:glow(i%2==0 and "ffd873" or "ff9d2e") end
        local bells={}
        for i=1,2 do bells[i]=k:ring("ffe7a0",2) end
        for i=1,12 do backTrail[i]=k:glow("ffd25e") end
        for i=1,3 do backGifts[i]=k:sprite(gifts[i]) end
        local back=k:sprite("sleigh");k:mirror(back,true)
        k:body()
        local lens,dust,stars={},{},{}
        for i=1,2 do lens[i]=k:sprite("glint") end
        for i=1,14 do dust[i]=k:glow(i%3==0 and "fffbe6" or "ffd25e") end
        for i=1,8 do stars[i]=k:sprite("glint","fff0b8") end
        for i=1,12 do frontTrail[i]=k:glow(i%3==0 and "fffbe6" or "ffc63d") end
        for i=1,3 do frontGifts[i]=k:sprite(gifts[i]) end
        local front=k:sprite("sleigh")
        return function(t,w,h,c)
            local laugh=c<.5 and math.max(0,math.sin(c*12.566))^1.5 or 0
            k.put(deep,w/2,h/2,w*2.5,nil,0,.52);k.put(warm,w/2,h/2,w*(1.85+.16*laugh),nil,0,.60+.25*laugh)
            for i,f in rays do
                local a=t*(i%2==0 and .22 or -.16)+i*.449;local long=w*(.62+.12*math.sin(t*1.7+i*2)+.10*laugh)
                k.put(f,w/2+math.cos(a)*long*.92,h/2+math.sin(a)*long*.92,long*1.5,w*(i%2==0 and .13 or .20),math.deg(a),.48)
            end
            for i,f in bells do local a=(c*2+(i-1)*.18)%1;k.put(f,w/2,h/2,w*(.95+.95*a),nil,0,c<.5 and (1-a)^1.8*.8 or 0) end
            local function orbit(a) return w/2+math.cos(a)*w*.88,h*.5+math.sin(a)*h*.30-math.cos(a)*h*.20,math.sin(a) end
            local angle=-t*1.25;local x,y,z=orbit(angle);local inFront=z>0
            k.show(front,inFront);k.show(back,not inFront)
            local size=w*(.50+.13*z);k.put(inFront and front or back,x,y,size,nil,(inFront and -1 or 1)*(7-10*math.cos(angle)),1)
            for i=1,12 do
                local tx,ty,tz=orbit(angle+.14+i*.085);local fade=(1-i/13)
                local wide=w*(.20*fade+.05)*(1+.25*math.sin(t*19+i*2.4))
                k.put(frontTrail[i],tx,ty+h*.03+math.sin(i*3.1+t*6)*h*.02*i/4,wide,nil,0,tz>0 and fade or 0)
                k.put(backTrail[i],tx,ty+h*.03,wide,nil,0,tz<=0 and fade*.85 or 0)
            end
            for i=1,3 do
                local tx,ty,tz=orbit(angle+.42+i*.40);local drop=math.sin(t*2.4+i*2)*h*.04+h*.06*i
                k.put(frontGifts[i],tx,ty+drop,w*(.17-.02*i),nil,t*120+i*80,tz>0 and 1 or 0);k.put(backGifts[i],tx,ty+drop,w*(.15-.02*i),nil,t*120+i*80,tz<=0 and 1 or 0)
            end
            local wink=c>.60 and c<.80 and math.sin((c-.60)/.20*math.pi) or 0
            k.put(lens[1],w*.335,h*.40,w*.22*laugh+1,nil,t*60,laugh);k.put(lens[2],w*.655,h*.40,w*.40*wink+1,nil,45*wink+t*30,wink)
            for i,f in dust do
                local a=(t*.42+scatter(i))%1;k.put(f,w*(.88+.10*math.sin(a*8+i)-a*.75*scatter(i+9)),h*(.14+1.0*a),w*.085*(1-.5*a),nil,0,math.sin(a*math.pi)*(.5+.5*math.sin(t*11+i*2)))
            end
            for i,f in stars do
                local a=i*.785+t*.15;local s=math.max(0,math.sin(t*1.9+i*2.2))^5
                k.put(f,w/2+math.cos(a)*w*(.70+.12*(i%2)),h/2+math.sin(a)*h*(.70+.12*(i%2)),w*.26*s+1,nil,t*40,s)
            end
        end
    end,
    bullet=function(k)
        local deep,warm=k:glow("ff2f3f"),k:glow("ffb733");local rays={}
        for i=1,6 do rays[i]=k:glow("ffd873") end
        k:body();local star,sparks=k:sprite("glint"),{}
        for i=1,6 do sparks[i]=k:glow("ffe08a") end
        return function(t,w,h,c)
            k.put(deep,w/2,h/2,w*2.4,nil,0,.62);k.put(warm,w/2,h/2,w*1.75,nil,0,.62)
            for i,f in rays do local a=t*.8+i*1.047;k.put(f,w/2+math.cos(a)*w*.58,h/2+math.sin(a)*h*.58,w*.85,w*.20,math.deg(a),.55) end
            local flash=math.max(0,math.sin(c*12.566))^3;k.put(star,w*.66,h*.36,w*.75*flash+1,nil,t*70,flash)
            for i,f in sparks do local a=-t*2.6+i*1.047;k.put(f,w/2+math.cos(a)*w*.66,h/2+math.sin(a)*h*.66,w*(.16+.08*math.sin(t*9+i)),nil,0,.9) end
        end
    end,
    tracer=function(k)
        local n=k:count(18,7);local bloom,strands,cores={},{},{};local aura,dust,stars,boxes={},{},{},{}
        for i=1,4 do aura[i]=k:glow(i%2==0 and "ff3b3b" or "ffb733") end
        local colors={"d3182c","ffc23a","fff0b0"}
        for r=1,k.compact and 1 or 3 do
            bloom[r]={};strands[r]={}
            for i=1,n do bloom[r][i]=k:glow(r==1 and "ff4a3d" or "ffc23a") end
            for i=1,n do strands[r][i]=k:box(colors[r]) end
        end
        for i=1,n do cores[i]=k:box("fffbe8") end
        for i=1,k:count(26,5) do dust[i]=k:glow(i%4==0 and "ffffff" or i%4==1 and "ff7a4a" or "ffd25e") end
        for i=1,k:count(6,1) do boxes[i]=k:sprite(gifts[i%3+1]) end
        for i=1,k:count(7,2) do stars[i]=k:sprite("glint") end
        local lamp,sleigh=k:glow("ffd873"),k:sprite("sleigh")
        return function(t,w,h)
            for i,f in aura do local u=(i-.5)/4;k.put(f,w*(1-u),h/2,w*.48,h*(3.6-1.6*u),0,.46-.07*i+.05*math.sin(t*7+i)) end
            for r,line in strands do
                local function y(u) return h/2+math.sin(u*10-t*6+r*2.094)*h*(.14+.34*u)*(1-.35*u) end
                for i,f in line do
                    local u,v=(i-1)/n,i/n;local turn=math.cos(u*10-t*6+r*2.094);local thick=h*(r==1 and .24 or .13)*(1-.7*u)*(.65+.35*turn)
                    k.line(bloom[r][i],w*(1-u),y(u),w*(1-v),y(v),thick*5.5,(.50-.35*u));k.line(f,w*(1-u),y(u),w*(1-v),y(v),thick,(1-u^1.5)*(.7+.3*turn))
                end
            end
            for i,f in cores do local u,v=(i-1)/n,i/n;k.line(f,w*(1-u),h/2,w*(1-v),h/2,h*(.10-.09*u),(1-u)*.95) end
            for i,f in dust do
                local a=(t*(.55+.12*(i%4))+scatter(i))%1;local lift=scatter(i+30)-.5
                k.put(f,w*(1-a),h/2+lift*h*(.6+2.6*a)+a*a*h*.7,h*(.52-.30*a),nil,0,math.sin(math.min(1,a*1.4)*math.pi)^.6*(.55+.45*math.sin(t*14+i*2.2)))
            end
            for i,f in boxes do
                local a=(t*.48+i/#boxes)%1;local hop=math.sin(a*math.pi*3)
                k.put(f,w*(.86-.86*a),h*(.5-.75*math.abs(hop)*(1-a)+.95*a*a),h*(.82-.34*a),nil,t*210*(i%2*2-1)+i*70,math.min(1,a*9)*math.min(1,(1-a)*4))
            end
            for i,f in stars do local a=(t*.4+i*.618)%1;local s=math.max(0,math.sin(t*6+i*2.1))^4;k.put(f,w*(1-a),h/2+math.sin(i*2.7)*h*.95*a,h*1.5*s+1,nil,t*80,s*(1-a*.5)) end
            local ride=math.sin(t*4.4);local gap=math.min(w*.20,h*2.1);k.put(lamp,w-gap,h*.42,h*4,h*3,0,.55)
            k.put(sleigh,w-gap,h*(.40+.13*ride),h*2.9,nil,-5*math.cos(t*4.4),1)
        end
    end,
    card=function(k)
        local moonlight,rays,stars={},{},{}
        for i=1,2 do moonlight[i]=k:glow(i==1 and "ffb94a" or "fff0bd") end
        for i=1,8 do rays[i]=k:glow("ffd873") end
        for i=1,12 do stars[i]=k:sprite("glint","fff3cf") end
        local windows,smoke,beams,drops,dust={},{},{},{},{}
        for i=1,9 do windows[i]=k:glow("ffc95e") end
        for i=1,9 do smoke[i]=k:glow("b7b4e6") end
        for i=1,5 do beams[i]=k:glow("ffe08a");drops[i]=k:sprite(gifts[i%3+1]) end
        for i=1,30 do dust[i]=k:glow(i%4==0 and "ffffff" or "ffcf52") end
        local lamp,sleigh=k:glow("ffdf8c"),k:sprite("sleigh");local snow={}
        for i=1,24 do snow[i]=k:box("f4f7ff",true) end
        local lights={{60,330},{132,345},{214,316},{318,361},{452,378},{650,361},{748,338},{842,316},{960,300}}
        local roofs={150,330,500,690,900}
        return function(t,w,h)
            local a=(t*.105)%1.25;local function path(q) return -130+q*1290,268-math.sin(math.clamp(q,0,1)*math.pi)*112+math.sin(q*21)*7 end
            local sx,sy=path(a);local near=math.max(0,1-math.abs(sx-794)/190)
            local mx,my,z=k.art(794,192,w,h)
            k.put(moonlight[1],mx,my,(470+80*near)*z,nil,0,.50+.25*near);k.put(moonlight[2],mx,my,(290+60*near)*z,nil,0,.16+.44*near)
            for i,f in rays do local q=t*.09+i*.785;k.put(f,mx+math.cos(q)*190*z,my+math.sin(q)*190*z,(230+40*math.sin(t+i))*z,26*z,math.deg(q),.22+.35*near) end
            for i,f in stars do local s=math.max(0,math.sin(t*1.2+i*2.4))^4;k.put(f,w*scatter(i),h*(.04+.38*scatter(i+20)),h*(.10+.10*(i%2))*s+1,nil,t*12,s*.95) end
            for i,f in windows do local x,y=k.art(lights[i][1],lights[i][2],w,h);k.put(f,x,y,(86+10*math.sin(t*3+i*2))*z,(70+8*math.sin(t*4+i))*z,0,.34+.10*math.sin(t*2.3+i*3)) end
            for i,f in smoke do local q=(t*.16+i/9)%1;local x,y=k.art(({87,345,925})[i%3+1]+q*42+math.sin(q*7+i)*8,({268,318,255})[i%3+1]-q*120,w,h);k.put(f,x,y,(18+50*q)*z,nil,0,.34*math.sin(q*math.pi)) end
            for i,f in drops do
                -- Each present leaves the sleigh as it passes overhead and lands on its own roof.
                local at=(roofs[i]+130)/1290;local age=math.clamp((a-at)*4.4,0,1);local x0,y0=path(at)
                local x,y=k.art(x0+math.sin(age*9)*9,y0+16+age^1.5*(330-y0),w,h);local live=age>0 and age<1
                k.put(beams[i],x,y,96*z,nil,0,live and .75*(1-age*.5) or 0);k.put(f,x,y,40*z,nil,math.sin(age*14)*24,live and math.min(1,(1-age)*7) or 0)
                if age>=1 then local burst=math.clamp((a-at-.2273)*9,0,1);k.put(beams[i],x,y,(90+190*burst)*z,nil,0,(1-burst)*.9) end
            end
            for i,f in dust do
                local q=a-i*.0105-.02;local px,py=path(q);local fall=i*i*.11
                local x,y=k.art(px+math.sin(i*5.1)*i*.5,py+14+fall+math.sin(i*2.3+t*5)*(3+i*.45),w,h)
                k.put(f,x,y,(34-.75*i)*z*(1+.3*math.sin(t*17+i*2.2)),nil,0,(1-i/31)*(q>0 and 1 or 0))
            end
            local x,y=k.art(sx,sy,w,h);local _,ahead=path(a+.01);k.put(lamp,x,y,230*z,150*z,0,.62);k.put(sleigh,x,y,158*z,nil,math.deg(math.atan2(ahead-sy,12.9))*.8,1)
            for i,f in snow do local q=(t*(.07+.03*(i%3))+scatter(i))%1;k.put(f,w*((scatter(i+50)+math.sin(t*.4+i)*.012)%1),h*q,h*(.012+.009*(i%3)),nil,0,.8) end
        end
    end,
}
