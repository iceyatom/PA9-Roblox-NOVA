-- Jack Frost: ferns of ice sprout from a frozen line, open, and break into glints.
return {key="jack_frost",name="Jack Frost",rarity="Epic",color="7fe0ff",length=3.8,fps=10,
    sheets={art="rbxassetid://95486365002796",extra="rbxassetid://101021494548296",card="rbxassetid://78811748425063"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},fern={"extra",768,0,256,1,1},glint={"extra",768,256,128,1,1}},
    pieces={
        skin={"Fern Frost","Six fronds of frost creep across a cold pane, glowing at their growing tips, then melt back."},
        bullet={"Perfect Flake","A six-armed crystal that grows its branches and throws a sweep of light."},
        tracer={"Cold Snap","A freezing line that sprouts ice ferns on both sides before they shatter into glints."},
        card={"First Freeze","Frost reaches in from every corner of a midnight window while new ferns keep opening."},
    },
    skin=function(k)
        local far,cold=k:glow("7f8cff"),k:glow("58cfff");k:body();local glints={}
        for i=1,5 do glints[i]=k:sprite("glint") end
        return function(t,w,h)
            local breathe=.5-.5*math.cos(t*3.927)
            k.put(far,w/2,h/2,w*2.3,nil,0,.30+.16*breathe);k.put(cold,w/2,h/2,w*1.7,nil,0,.28+.28*breathe)
            for i,f in glints do
                local spark=math.max(0,math.sin(t*1.9+i*2.6))^14
                k.put(f,w*(.08+.84*((i*.618)%1)),h*(.08+.84*((i*.382+.2)%1)),w*.34*(.4+.6*spark),nil,45*spark,spark)
            end
        end
    end,
    bullet=function(k)
        local cold=k:glow("58cfff");k:body()
        return function(t,w,h) k.put(cold,w/2,h/2,w*1.7,nil,0,.52+.16*math.sin(t*3.9)) end
    end,
    tracer=function(k)
        local n,m=k:count(12,5),k:count(6,2);local segs=k:count(7,4);local bloom,core,ferns,glints={},{},{},{}
        for i=1,segs do bloom[i]=k:glow(i%2==0 and "3fa8ff" or "62e4ff") end
        for i=1,n do ferns[i]=k:sprite("fern") end
        for i=1,segs do core[i]=k:box("effcff",true) end
        for i=1,m do glints[i]=k:sprite("glint") end
        return function(t,w,h)
            for i=1,segs do
                local a,b=(i-1)/segs,i/segs
                -- Frost never bends: the line is a run of straight, slightly broken facets.
                local ya,yb=h/2+(i%2*2-1)*h*.05*a*2,h/2-(i%2*2-1)*h*.05*b*2
                k.line(core[i],w*(1-a),ya,w*(1-b),yb,h*(.16-.12*a),1-.6*a);k.line(bloom[i],w*(1-a),ya,w*(1-b),yb,h*(2.2-1.2*a),.70-.45*a)
            end
            for i,f in ferns do
                local u=((i-.5)/n+t*.22)%1;local side=i%2*2-1
                local open=math.min(1,u*3.4);local fade=math.min(1,(1-u)*3)
                local size=h*1.55*open*(1-.35*u);local angle=180-side*(58-14*u)
                local r=math.rad(angle);k.put(f,w*(1-u)+math.cos(r)*size*.46,h/2+math.sin(r)*size*.46,size,nil,angle,fade*.95)
            end
            for i,f in glints do
                local u=(i-.3)/m;local s=math.max(0,math.sin(t*5+i*2.2))^6
                k.put(f,w*(1-u),h/2+math.sin(i*4.1)*h*.9*u,h*1.3*s+1,nil,0,s)
            end
        end
    end,
    card=function(k)
        local mist,ferns,glints={},{},{}
        for i=1,3 do mist[i]=k:glow(i==2 and "8ea2ff" or "5fd0ff") end
        for i=1,8 do ferns[i]=k:sprite("fern") end
        for i=1,10 do glints[i]=k:sprite("glint") end
        return function(t,w,h)
            for i,f in mist do k.put(f,w*(.5+.42*math.sin(t*.22+i*2.1)),h*(.75+.1*math.sin(t*.4+i)),w*.55,h*.8,0,.16+.05*math.sin(t*.8+i)) end
            for i,f in ferns do
                local cycle=(t*.13+i/8)%1;local grow=math.min(1,cycle*2.6);local fade=math.min(1,(1-cycle)*4)
                local left=i%2==0;local size=h*.62*grow;local angle=(left and -8 or 188)+math.sin(i*2.7)*34;local r=math.rad(angle)
                local x,y=left and 0 or w,h*(.12+.76*((i*.382)%1))
                k.put(f,x+math.cos(r)*size*.46,y+math.sin(r)*size*.46,size,nil,angle,fade*.85)
            end
            for i,f in glints do local s=math.max(0,math.sin(t*1.3+i*1.7))^12;k.put(f,w*((i*.618)%1),h*((i*.271+.1)%1),h*.26*s+1,nil,0,s*.9) end
        end
    end,
}
