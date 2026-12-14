-- Gingerbread: a piped icing squiggle with crumbs that shake loose and fall.
return {key="gingerbread",name="Gingerbread",rarity="Uncommon",color="c07a3c",length=2.8,fps=8,
    sheets={art="rbxassetid://74508273473570",card="rbxassetid://106826634381747"},
    cells={skin={"art",0,0,256,4,8},bullet={"art",0,512,192,4,8},crumb={"art",768,512,256,1,1},gum={"art",768,768,256,1,1}},
    pieces={
        skin={"Cookie Cottage","A gingerbread house front with icing shingles, a sugar-glass window and gumdrops that jiggle one after another."},
        bullet={"Iced Cookie","A round cookie with piped trim that rocks on its gumdrop."},
        tracer={"Crumb Trail","A wobbly line of white icing that sheds crumbs and gumdrops."},
        card={"Cookie Lane","A street of gingerbread houses on a dark cocoa board, with sugar sifting down."},
    },
    tracer=function(k)
        local n,m=k:count(14,7),k:count(7,3);local ice,bits={},{}
        for i=1,n do ice[i]=k:box("fff6e6",true) end
        for i=1,m do bits[i]=k:sprite(i%3==0 and "gum" or "crumb") end
        return function(t,w,h)
            local function y(u) return h/2+math.sin(u*15)*h*.26 end
            for i,f in ice do k.line(f,w*(1-(i-1)/n),y((i-1)/n),w*(1-i/n),y(i/n),h*(.30-.2*i/n),1) end
            for i,f in bits do
                local age=(t*.7+i*.29)%1;local u=((i-.5)/m*.75+age*.2)
                k.put(f,w*(1-u),y(u)+h*(.2+1.1*age*age),h*(.5-.25*age)*(i%3==0 and 1.15 or 1),nil,t*90+i*50,1-age^3)
            end
        end
    end,
    card=function(k)
        local sugar={}
        for i=1,14 do sugar[i]=k:box("fff6e6",true) end
        return function(t,w,h)
            for i,f in sugar do
                local y=(i*.371+t*.07*(1+i%3*.3))%1;local size=h*(.012+.008*(i%3))
                k.put(f,w*((i*.618)%1)+math.sin(t*.6+i)*h*.03,y*h,size,size,0,.75)
            end
        end
    end,
}
