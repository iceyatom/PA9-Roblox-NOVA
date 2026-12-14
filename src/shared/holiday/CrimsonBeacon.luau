-- Crimson Beacon: one heartbeat of red light in the fog. Everything keeps time with the nose.
local function scatter(i) return math.sin(i*41.37)*917.31%1 end
local function beat(c) return math.max(math.exp(-((c-.10)/.055)^2),.75*math.exp(-((c-.30)/.065)^2)) end
return {key="crimson_beacon",name="Crimson Beacon",rarity="Cosmic",color="ff2440",length=5.2,fps=9,
    sheets={art="rbxassetid://101923463570470",extra="rbxassetid://106502838191880",card="rbxassetid://111153102507150"},
    cells={skin={"art",0,0,256,4,16},bullet={"extra",0,0,192,4,16},beam={"extra",768,0,256,1,1},stag={"extra",0,768,128,8,8}},
    pieces={
        skin={"Fogbreaker","A reindeer cut from midnight obsidian. Its ruby nose beats like a heart, and each beat throws searchlights and arcs of light between its antlers."},
        bullet={"Heart of the Storm","A faceted ruby with a fire inside, sweeping two beams like a lighthouse."},
        tracer={"Constellation Run","A red beam splits the dark while a herd drawn in starlight gallops along it."},
        card={"The One Who Leads","He stands on the ridge and sweeps the forest with red light as his herd runs across the sky."},
    },
    skin=function(k)
        local night,red,hot=k:glow("4a3bff"),k:glow("ff1f3d"),k:glow("ff5a6c");local beams,rings,herd={},{},{}
        for i=1,4 do beams[i]=k:sprite("beam",i<=2 and "ff3550" or "ff7a88") end
        for i=1,3 do rings[i]=k:ring(i==1 and "ffd0d6" or "ff3c55",2) end
        for i=1,3 do herd[i]=k:sprite("stag") end
        k:body()
        local flare,streak,core=k:glow("ff2c46"),k:glow("ff93a0"),k:glow("ffffff");local arcs,glowArcs,motes,fog={},{},{},{}
        for i=1,18 do glowArcs[i]=k:glow("ff4f78") end
        for i=1,18 do arcs[i]=k:box("ffe6ea") end
        for i=1,16 do motes[i]=k:glow(i%3==0 and "ffffff" or i%3==1 and "ff6f84" or "9fa8ff") end
        for i=1,4 do fog[i]=k:glow("8a6fd0") end
        return function(t,w,h,c)
            local b=beat(c);local nx,ny=w/2,h*.705
            k.put(night,w/2,h/2,w*2.6,nil,0,.50);k.put(red,nx,ny,w*(1.9+.75*b),nil,0,.38+.50*b);k.put(hot,nx,ny,w*(1.1+.6*b),nil,0,.25+.55*b)
            for i,f in beams do
                local a=t*(i<=2 and .9 or -.55)+(i%2)*math.pi+(i>2 and 1.1 or 0);local long=w*(i<=2 and 1.45 or 1.05)*(1+.22*b)
                k.put(f,nx+math.cos(a)*long*.5,ny+math.sin(a)*long*.5,long,long*(.46+.16*b),math.deg(a),(i<=2 and .62 or .40)+.38*b)
            end
            for i,f in rings do local a=math.clamp((c-.10-(i-1)*.10)*1.75,0,1);k.put(f,nx,ny,w*(.35+1.85*a),nil,0,a>0 and a<1 and (1-a)^1.7 or 0) end
            for i,f in herd do
                -- The herd circles the whole sky; its near side passes below, its far side above.
                local a=t*.75+i*.42;local front=math.sin(a)
                k:frame(f,"stag",t*13+i*2);k:mirror(f,front>0)
                k.put(f,w/2+math.cos(a)*w*.93,h*.5+front*h*.70,w*(.40+.08*front),nil,(front>0 and 1 or -1)*-math.cos(a)*16,.95)
            end
            k.put(flare,nx,ny,w*(.62+.55*b),nil,0,.35+.60*b);k.put(streak,nx,ny,w*(1.3+1.5*b),w*(.055+.05*b),0,.30+.70*b);k.put(core,nx,ny,w*(.14+.24*b),nil,0,.15+.80*b)
            for j=0,2 do
                -- A jagged arc jumps from antler to antler just after each beat.
                local seed=math.floor(t*14)+j*31;local live=math.max(b,math.max(0,math.sin(t*1.9+j*2))^10)
                local x0,y0=w*(.035+.10*j),h*(.025-.02*j);local x1,y1=w-x0,y0;local px,py=x0,y0
                for i=1,6 do
                    local u=i/6;local jag=i<6 and (scatter(seed*7+i)-.5)*h*.20 or 0
                    local x,y=x0+(x1-x0)*u,y0-math.sin(u*math.pi)*h*(.20+.10*j)+jag;local f=j*6+i
                    k.line(arcs[f],px,py,x,y,math.max(1,w*.012),live*(.95-.25*j));k.line(glowArcs[f],px,py,x,y,w*.11,live*.65);px,py=x,y
                end
            end
            for i,f in motes do local a=(t*.34+scatter(i))%1;local side=i%2*2-1;k.put(f,w*(.5+side*(.14+.40*scatter(i+9)))+math.sin(a*7+i)*w*.06,h*(.06-.52*a),w*.085*(1-.6*a),nil,0,math.sin(a*math.pi)*(.5+.5*math.sin(t*9+i*2.3))) end
            for i,f in fog do local a=(t*.12+i/4)%1;k.put(f,w*(1.45-1.9*a),h*(.98+.05*math.sin(i*2+t)),w*.95,h*.36,0,.34*math.sin(a*math.pi)) end
        end
    end,
    bullet=function(k)
        local night,red=k:glow("4a3bff"),k:glow("ff1f3d");local beams={}
        for i=1,2 do beams[i]=k:sprite("beam","ff3550") end
        local ring=k:ring("ffc2ca",2);k:body();local streak,core=k:glow("ff93a0"),k:glow("ffffff")
        return function(t,w,h,c)
            local b=beat(c);k.put(night,w/2,h/2,w*2.6,nil,0,.48);k.put(red,w/2,h/2,w*(1.8+.6*b),nil,0,.62+.3*b)
            for i,f in beams do local a=t*2.1+i*math.pi;local long=w*(1.5+.3*b);k.put(f,w/2+math.cos(a)*long*.5,h/2+math.sin(a)*long*.5,long,long*.5,math.deg(a),.68+.32*b) end
            k.put(ring,w/2,h/2,w*(1+1.1*c),nil,0,(1-c)^2);k.put(streak,w/2,h/2,w*(1.5+1.2*b),w*(.07+.05*b),0,.30+.65*b);k.put(core,w/2,h/2,w*(.25+.35*b),nil,0,.12+.60*b)
        end
    end,
    tracer=function(k)
        local n=k:count(16,7);local haze,outer,inner,core={},{},{},{};local cone=k:sprite("beam","ff3550")
        for i=1,4 do haze[i]=k:glow(i%2==0 and "5a3cff" or "ff1f3d") end
        for i=1,n do outer[i]=k:glow("ff1f3d") end
        for i=1,n do inner[i]=k:glow("ff8090") end
        for i=1,n do core[i]=k:box("fff0f2") end
        local branches,glowB,tips,herd,halos,rings,motes={},{},{},{},{},{},{}
        local forks=k:count(8,2)
        for i=1,forks*3 do glowB[i]=k:glow("ff4f78") end
        for i=1,forks*3 do branches[i]=k:box("ffd9e0") end
        for i=1,forks*2 do tips[i]=k:glow("ffffff") end
        for i=1,k:count(3,2) do rings[i]=k:ring("ff6074",1.5) end
        for i=1,k:count(4,1) do halos[i]=k:glow(i%2==0 and "7f7bff" or "ff5a78");herd[i]=k:sprite("stag") end
        for i=1,k:count(16,3) do motes[i]=k:glow(i%3==0 and "b9c0ff" or "ff8c9c") end
        return function(t,w,h)
            local c=(t*9/16)%1;local b=beat(c)
            for i,f in haze do local u=(i-.5)/4;k.put(f,w*(1-u),h/2,w*.50,h*(4-1.9*u)*(1+.2*b),0,.44-.06*i+.10*b) end
            k.put(cone,w*.46,h/2,w*1.08,h*(3.2+.9*b),180,.36+.34*b)
            for i=1,n do
                local u,v=(i-1)/n,i/n
                -- Each heartbeat runs back down the beam as a swelling of light.
                local pulse=math.exp(-((((u-t*1.5)%1)-.5)/.10)^2);local thin=(1-u)^.8
                k.line(outer[i],w*(1-u),h/2,w*(1-v),h/2,h*(1.9+1.6*pulse)*thin,.62*thin+.05);k.line(inner[i],w*(1-u),h/2,w*(1-v),h/2,h*(.75+.75*pulse)*thin,.80*thin);k.line(core[i],w*(1-u),h/2,w*(1-v),h/2,h*(.15+.14*pulse)*thin+.4,thin)
            end
            for i=1,forks do
                -- Antlers of light fork off the beam, grow, and let go.
                local life=(t*.85+i/forks)%1;local side=i%2*2-1;local u=.04+.90*life;local grow=math.min(1,life*4.5);local fade=math.min(1,(1-life)*2.6)
                local x,y=w*(1-u),h/2;local s=h*(1.55-.55*u)*grow;local j=(i-1)*3
                local ax,ay=x-s*.42,y+side*s*.50;local bx,by=x-s*1.10,y+side*s*.78;local dx,dy=x-s*.50,y+side*s*1.12
                for q,l in {{x,y,ax,ay},{ax,ay,bx,by},{ax,ay,dx,dy}} do k.line(glowB[j+q],l[1],l[2],l[3],l[4],h*.50,fade*.60);k.line(branches[j+q],l[1],l[2],l[3],l[4],math.max(1,h*(q==1 and .085 or .06)),fade) end
                k.put(tips[(i-1)*2+1],bx,by,h*(.38+.3*b),nil,0,fade);k.put(tips[(i-1)*2+2],dx,dy,h*(.38+.3*b),nil,0,fade)
            end
            for i,f in rings do local a=(c*1.1+i/#rings)%1;k.put(f,w-a*w*.5,h/2,h*(.6+2.6*a)*.42,h*(.6+2.6*a),0,(1-a)^1.5*.8) end
            for i,f in herd do
                local u=(i-.35)/#herd*.92;local bound=math.abs(math.sin(t*6.5+i*1.2));local size=h*(2.5-1.0*u)
                local x,y=w*(1-u)-h*.5,h*(.30-.26*bound)
                k:frame(f,"stag",t*16+i*3);k.put(halos[i],x,y,size*1.25,nil,0,.34*(1-u*.6));k.put(f,x,y,size,nil,-5+10*bound,1-.55*u)
            end
            for i,f in motes do local a=(t*(.6+.15*(i%3))+scatter(i))%1;k.put(f,w*(1-a),h/2+(scatter(i+20)-.5)*h*(.8+2.8*a),h*(.40-.24*a),nil,0,math.sin(a*math.pi)*(.5+.5*math.sin(t*13+i*2))) end
        end
    end,
    card=function(k)
        local stars,herd,trails={},{},{}
        for i=1,18 do stars[i]=k:glow(i%4==0 and "ffc9d2" or "dfe4ff") end
        for i=1,20 do trails[i]=k:glow("b7bfff") end
        for i=1,5 do herd[i]=k:sprite("stag") end
        local fogBack,wide,beam,tight,fogLit={},k:sprite("beam","ff2c48"),k:sprite("beam","ff4a62"),k:sprite("beam","ffd3d9"),{}
        for i=1,5 do fogBack[i]=k:glow("4b3f92") end
        for i=1,6 do fogLit[i]=k:glow("ff3550") end
        local halo,flare,streak,core=k:glow("ff1f3d"),k:glow("ff5a6c"),k:glow("ff93a0"),k:glow("ffffff");local rings,tips,embers={},{},{}
        for i=1,3 do rings[i]=k:ring("ff8090",1.6) end
        for i=1,5 do tips[i]=k:glow("ffd9dc") end
        for i=1,14 do embers[i]=k:glow(i%3==0 and "ffffff" or "ff7488") end
        local antlers={{821,134},{848,139},{797,153},{866,163},{809,180}}
        return function(t,w,h)
            local c=(t*.42)%1;local b=beat(c);local nx,ny,z=k.art(780,220,w,h)
            for i,f in stars do k.put(f,w*scatter(i),h*(.02+.42*scatter(i+30)),h*(.035+.03*(i%3)),nil,0,.35+.65*math.sin(t*(1+i%3*.4)+i*2)^2) end
            local run=(t*.075)%1.2
            for i,f in herd do
                local q=run-(i-1)*.062-.02*(i%2);local x,y=k.art(-110+q*1270,184-math.sin(q*math.pi)*38+(i%2)*22-math.abs(math.sin(t*6+i))*7,w,h)
                local live=math.clamp(q*8,0,1)*math.clamp((1-q)*7,0,1)
                k:frame(f,"stag",t*14+i*3);k.put(f,x,y,(112-7*i)*z,nil,-4+8*math.abs(math.sin(t*6+i)),live)
                for j=1,4 do k.put(trails[(i-1)*4+j],x-(38+j*24)*z,y+(6+4*math.sin(t*7+i+j))*z,(26-4*j)*z,nil,0,live*(.75-.15*j)) end
            end
            for i,f in fogBack do local a=(t*.03+i/5)%1;k.put(f,w*(1.3-1.6*a),h*(.80+.06*math.sin(i*2)),w*.6,h*.5,0,.45*math.sin(a*math.pi)) end
            -- The sweep: slow across the trees, brighter on the beat, always away from the herd.
            local sweep=180+15*math.sin(t*.55)+4*math.sin(t*1.3);local r=math.rad(sweep);local long=880*z*(1+.06*b)
            local bx,by=nx+math.cos(r)*long*.5,ny-math.sin(r)*-long*.5
            k.put(wide,bx,by,long,long*(.52+.10*b),sweep,.34+.22*b);k.put(beam,bx,by,long,long*.30,sweep,.48+.30*b);k.put(tight,nx+math.cos(r)*long*.28,ny+math.sin(r)*long*.28,long*.56,long*.09,sweep,.45+.45*b)
            for i,f in fogLit do local u=(i-.3)/6;local d=u*long*.95;local puff=.5+.5*math.sin(t*.9+i*2.2);k.put(f,nx+math.cos(r)*d+math.sin(t*.4+i)*12*z,ny+math.sin(r)*d+math.sin(t*.7+i*3)*18*z,(120+170*u)*z,(60+120*u)*z,0,(.16+.16*puff+.16*b)*(1-u*.55)) end
            k.put(halo,nx,ny,(330+200*b)*z,nil,0,.50+.40*b);k.put(flare,nx,ny,(120+110*b)*z,nil,0,.60+.40*b);k.put(streak,nx,ny,(380+420*b)*z,(13+12*b)*z,0,.35+.65*b);k.put(core,nx,ny,(26+34*b)*z,nil,0,.7+.3*b)
            for i,f in rings do local a=math.clamp((c-.10-(i-1)*.08)*1.5,0,1);k.put(f,nx,ny,(30+620*a)*z,nil,0,a>0 and a<1 and (1-a)^2*.9 or 0) end
            for i,f in tips do local x,y=k.art(antlers[i][1],antlers[i][2],w,h);k.put(f,x,y,(26+16*math.max(0,math.sin(t*2.4+i*1.7))+22*b)*z,nil,0,.9) end
            for i,f in embers do local a=(t*.17+scatter(i))%1;local x,y=k.art(835+(scatter(i+9)-.5)*150+math.sin(a*8+i)*12,150-a*120,w,h);k.put(f,x,y,(18-9*a)*z,nil,0,math.sin(a*math.pi)*(.5+.5*math.sin(t*8+i*2))) end
        end
    end,
}
