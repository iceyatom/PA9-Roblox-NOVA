-- Polar Lights: curtains of light. Every ray is a tall strip; together they fold like cloth.
local function hue(v) -- green at the hem, then teal, violet and back
    local c={"5bffa8","2fe6c8","3fb4ff","a45bff","e05bd0","5bffa8"};return c[math.floor(v%1*5)+1]
end
return {key="polar_lights",name="Polar Lights",rarity="Legendary",color="3fe8b0",length=4.2,fps=8,
    sheets={art="rbxassetid://109149775643328",extra="rbxassetid://89922824627624",card="rbxassetid://114919549282262"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},ray={"extra",768,0,128,1,1,256}},
    pieces={
        skin={"Arctic Window","Aurora folds over a frozen lake and its reflection. The brightest rays climb right out of the top."},
        bullet={"Charged World","A small dark planet wrapped in five moving bands of aurora."},
        tracer={"Solar Wind","A folding curtain of green and violet light that hangs in the air behind the shot."},
        card={"Seventy North","The whole sky ripples above black mountains and a mirror lake, with the odd falling star."},
    },
    skin=function(k)
        local sky,low=k:glow("5b7bff"),k:glow("38f0b0");local rays,stars={},{}
        for i=1,13 do rays[i]=k:sprite("ray") end
        k:body()
        for i=1,7 do stars[i]=k:glow("dffcff") end
        return function(t,w,h)
            k.put(sky,w/2,h*.2,w*2.3,h*2,0,.42+.07*math.sin(t*.9));k.put(low,w/2,h*.55,w*1.9,h*1.5,0,.36+.08*math.sin(t*1.3+1))
            for i,f in rays do
                local u=(i-1)/12;local fold=math.sin(u*7+t*.9)*.5+math.sin(u*13-t*1.3)*.3
                local tall=h*(.80+.50*math.sin(u*9+t*1.1)^2)
                k.tint(f,hue(.12+u*.5+t*.03+fold*.12))
                k.put(f,w*(.04+.92*u)+fold*w*.05,h*.24-tall*.42,w*.20,tall,fold*7,.45+.50*math.max(0,math.sin(u*11-t*1.6)))
            end
            for i,f in stars do local s=math.max(0,math.sin(t*1.1+i*2.3))^4;k.put(f,w*(-.35+1.7*((i*.618)%1)),h*(-.45+.55*((i*.382)%1)),w*.10,nil,0,s*.8) end
        end
    end,
    bullet=function(k)
        local a,b=k:glow("46f7b4"),k:glow("a65bff");k:body()
        return function(t,w,h) k.put(b,w*(.5+.12*math.cos(t)),h*(.5+.12*math.sin(t)),w*2.1,nil,0,.52);k.put(a,w*(.5-.1*math.cos(t)),h*(.5-.1*math.sin(t)),w*1.65,nil,0,.50+.08*math.sin(t*2)) end
    end,
    tracer=function(k)
        local n,m=k:count(26,9),k:count(7,2);local haze,hem,rays,motes={},{},{},{}
        for i=1,4 do haze[i]=k:glow(hue(.15+i*.2)) end
        for i=1,n do rays[i]=k:sprite("ray") end
        for i=1,n do hem[i]=k:box("eafff6",true) end
        for i=1,m do motes[i]=k:glow("e8fff8") end
        return function(t,w,h)
            local function fold(u) return (math.sin(u*9-t*2.6)*.34+math.sin(u*17+t*1.8)*.14)*h*u^.6 end
            for i,f in haze do local u=(i-.5)/4;k.put(f,w*(1-u),h*.35+fold(u),w*.5,h*(2.6-.6*u),0,.34-.06*i) end
            for i,f in rays do
                local u=(i-1)/n;local y=h/2+fold(u);local tall=h*(1.5+1.5*math.sin(u*8-t*2)^2)*(1-.35*u)
                k.tint(f,hue(u*.75-t*.16))
                k.put(f,w*(1-u)-h*.1,y-tall*.40,math.max(h*.55,w/n*2.7),tall,-5+math.sin(u*9-t*2.6)*6,(.62+.38*math.sin(u*21-t*5))*(1-u^1.6))
                local v=i/n;k.line(hem[i],w*(1-u),y,w*(1-v),h/2+fold(v),math.max(1,h*(.12-.08*u)),(1-u)*.95)
            end
            for i,f in motes do local a=(t*.5+i*.618)%1;k.put(f,w*(1-a),h*(.5-1.5*math.sin(a*2.5)*((i*.377)%1)),h*.45*(1-a)+1,nil,0,math.sin(a*math.pi)*(.5+.5*math.sin(t*8+i*2))) end
        end
    end,
    card=function(k)
        local n=34;local haze,rays,mirror={},{},{}
        for i=1,4 do haze[i]=k:glow(hue(.1+i*.22)) end
        for i=1,n do rays[i]=k:sprite("ray") end
        for i=1,12 do mirror[i]=k:glow("4af0b8") end
        local streak,head=k:box("eafcff",true),k:glow("ffffff")
        return function(t,w,h)
            local _,shore,z=k.art(0,356,w,h)
            for i,f in haze do k.put(f,w*(.5+.46*math.sin(t*.17+i*1.6)),h*.32,w*.62,h*1.1,0,.20+.06*math.sin(t*.6+i)) end
            for i,f in rays do
                local u=(i-1)/(n-1);local sheet=i%2
                local fold=math.sin(u*(7+sheet*3)+t*(.55-.9*sheet)+sheet*2)*.6+math.sin(u*15-t*.8)*.25
                local tall=h*(.50+.34*math.sin(u*10+t*.7+sheet)^2)
                k.tint(f,hue(.08+u*.55+sheet*.22+t*.02))
                -- Calmer through the middle, where the nameplate sits.
                local calm=.50+.50*math.min(1,math.abs(u-.5)*3)
                k.put(f,w*u+fold*w*.02,h*(.52+.06*fold+.07*sheet)-tall*.40,w*.075,tall,fold*6,(.28+.50*math.max(0,math.sin(u*12-t*.9+sheet*1.5)))*calm)
            end
            for i,f in mirror do
                local u=(i-.5)/12;k.tint(f,hue(.1+u*.55+t*.02))
                k.put(f,w*u+math.sin(t*1.4+i)*w*.008,shore+h*.07,w*.10,h*.16,0,.16+.18*math.max(0,math.sin(u*12-t*.9)))
            end
            local a=(t*.14)%1;local run=math.clamp(a*9,0,1);local x,y=w*(.78-.34*run),h*(.04+.26*run)
            k.line(streak,x,y,x+w*.09*run,y-h*.07*run,h*.012,(1-run)*math.min(1,run*6));k.put(head,x,y,h*.20,nil,0,(1-run)*math.min(1,run*6))
        end
    end,
}
