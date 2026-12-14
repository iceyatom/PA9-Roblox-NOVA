-- Sugar Plum: two satin ribbons pirouette around each other, scattering petals and gold dust.
return {key="sugar_plum",name="Sugar Plum",rarity="Legendary",color="e673b7",length=4.2,fps=14,
    sheets={art="rbxassetid://79215465066063",extra="rbxassetid://70841568307961",dance="rbxassetid://110711215915501",card="rbxassetid://97348918244172"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},petal={"extra",768,0,128,1,1},dancer={"dance",0,0,128,6,12,256}},
    pieces={
        skin={"Music Box","A porcelain dancer pirouettes in five layers of satin inside a velvet and rose-gold box. Petals circle the lid."},
        bullet={"Crystal Plum","A sugar-frosted plum with a satin blossom, glittering as it tips."},
        tracer={"Pas de Deux","Twin ribbons of rose and violet satin wind around each other in a cloud of petals and gold dust."},
        card={"Land of Sweets","Two dancers turn on their toes among giant satin blooms while gold dust spirals past."},
    },
    skin=function(k)
        local rose,plum=k:glow("ff8fcb"),k:glow("a845e0");k:body();local petals,dust={},{}
        for i=1,6 do petals[i]=k:sprite("petal") end
        for i=1,12 do dust[i]=k:glow(i%3==0 and "ffffff" or "ffd9a0") end
        return function(t,w,h)
            local swell=.5+.5*math.sin(t*1.8)
            k.put(plum,w/2,h/2,w*(2.2+.1*swell),nil,0,.55);k.put(rose,w/2,h/2,w*(1.65+.1*swell),nil,0,.45+.2*swell)
            for i,f in petals do
                local a=t*.9+i*1.047;local r=.66+.07*math.sin(t*1.3+i*2);local depth=.5+.5*math.sin(a)
                k.put(f,w/2+math.cos(a)*w*r,h/2+math.sin(a)*h*r*.92,w*(.15+.05*depth),w*(.15+.05*depth)*(.45+.55*math.abs(math.cos(t*1.7+i))),math.deg(a)+t*50,.75+.25*depth)
            end
            for i,f in dust do
                local a=(t*.32+i*.618)%1;local turn=i*2.4+a*3.6
                k.put(f,w/2+math.cos(turn)*w*(.30+.62*a),h/2+math.sin(turn)*h*(.30+.62*a),w*.085*(1-a*.5),nil,0,math.sin(a*math.pi)*(.55+.45*math.sin(t*9+i*2)))
            end
        end
    end,
    bullet=function(k)
        local rose,plum=k:glow("ff9ad0"),k:glow("9a3fe0");k:body();local orbit={}
        for i=1,4 do orbit[i]=k:glow("ffe2b0") end
        return function(t,w,h)
            k.put(plum,w/2,h/2,w*2.1,nil,0,.60);k.put(rose,w/2,h/2,w*1.6,nil,0,.48+.08*math.sin(t*3))
            for i,f in orbit do local a=t*2.6+i*1.571;k.put(f,w/2+math.cos(a)*w*.62,h/2+math.sin(a)*h*.62*math.cos(t*.7+i),w*.22,nil,0,.8) end
        end
    end,
    tracer=function(k)
        local n=k:count(20,8);local cloud,bloom,satin,light={},{},{},{};local petals,dust={},{}
        for i=1,3 do cloud[i]=k:glow(i==2 and "a845e0" or "ff7fc0") end
        for r=1,2 do bloom[r]={};satin[r]={};light[r]={}
            for i=1,n do bloom[r][i]=k:glow(r==1 and "ff6fb8" or "a85cff") end
            for i=1,n do satin[r][i]=k:box(r==1 and "ff9acb" or "c48bff") end
            for i=1,n do light[r][i]=k:box("fff2fa") end
        end
        for i=1,k:count(9,2) do petals[i]=k:sprite("petal") end
        for i=1,k:count(16,3) do dust[i]=k:glow(i%3==0 and "ffffff" or "ffd9a0") end
        return function(t,w,h)
            for i,f in cloud do k.put(f,w*(1.1-i*.3),h/2,w*.62,h*(2.9-.5*i),0,.34-.06*i) end
            for r=1,2 do
                local function at(u) local a=u*11-t*5+r*math.pi;return h/2+math.sin(a)*h*(.16+.62*u*(1-u*.35)),math.cos(a) end
                for i=1,n do
                    local u,v=(i-1)/n,i/n;local y1,z=at(u);local y2=at(v)
                    -- Width follows the turn: broad when the satin faces us, a thin edge when it does not.
                    local width=h*(.10+.26*math.abs(z))*(1-.55*u);local front=.62+.38*z
                    k.line(bloom[r][i],w*(1-u),y1,w*(1-v),y2,width*4.2,.46*(1-u)+.05);k.line(satin[r][i],w*(1-u),y1,w*(1-v),y2,width,front*(1-.65*u))
                    k.line(light[r][i],w*(1-u),y1-width*.18,w*(1-v),y2-width*.18,width*.22,math.max(0,z)*(1-u)*.95)
                end
            end
            for i,f in petals do
                local a=(t*.42+i*.618)%1;k.put(f,w*(1-a),h/2+math.sin(a*8+i*2)*h*(.2+1.0*a),h*(.62-.25*a),h*(.62-.25*a)*(.4+.6*math.abs(math.cos(t*2.2+i))),t*110+i*60,math.sin(a*math.pi))
            end
            for i,f in dust do
                local a=(t*.62+i*.382)%1;k.put(f,w*(1-a),h/2+math.sin(i*2.4+a*5)*h*1.05*a^.5,h*.42*(1-a*.6),nil,0,math.sin(a*math.pi)*(.5+.5*math.sin(t*12+i*2)))
            end
        end
    end,
    card=function(k)
        local pools,petals,dust,girls={},{},{},{}
        for i=1,4 do pools[i]=k:glow(i%2==0 and "a845e0" or "ff8fcb") end
        for i=1,26 do dust[i]=k:glow(i%4==0 and "ffffff" or "ffd9a0") end
        for i=1,2 do girls[i]=k:sprite("dancer") end
        for i=1,11 do petals[i]=k:sprite("petal") end
        return function(t,w,h)
            for i,f in pools do local x,y,z=k.art(i<=2 and 228 or 796,i%2==0 and 360 or 250,w,h);k.put(f,x,y,(i%2==0 and 330 or 270)*z,(i%2==0 and 130 or 380)*z,0,.34+.08*math.sin(t*1.6+i)) end
            for i,f in girls do
                local x,y,z=k.art(i==1 and 228 or 796,252+math.sin(t*2.4+i)*3,w,h)
                k:frame(f,"dancer",(i==1 and t or -t)*11);k.put(f,x,y,142*z,284*z,0,1)
            end
            for i,f in dust do
                local side=i%2==0 and 228 or 796;local a=(t*.16+i*.0769)%1;local turn=a*13+i
                local x,y,z=k.art(side+math.cos(turn)*(40+120*a),390-a*300,w,h)
                k.put(f,x,y,(16+12*(i%3))*z,nil,0,math.sin(a*math.pi)*(.55+.45*math.sin(t*7+i*2)))
            end
            for i,f in petals do
                local a=(t*.075*(1+i%3*.25)+i*.618)%1
                k.put(f,w*((i*.271+.06*math.sin(t*.5+i))%1),h*(a*1.25-.12),h*.11,h*.11*(.35+.65*math.abs(math.cos(t*1.3+i))),t*35+i*70,.85)
            end
        end
    end,
}
