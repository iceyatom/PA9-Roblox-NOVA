-- Ugly Sweater: a dropped row of stitches that ends in one loose crimped strand.
return {key="ugly_sweater",name="Ugly Sweater",rarity="Common",color="f0702a",length=2.5,
    sheets={art="rbxassetid://126409282223265",card="rbxassetid://117571008515035"},
    cells={skin={"art",0,0,512,1,1},bullet={"art",512,0,512,1,1},stitch={"art",0,512,256,1,1}},
    pieces={
        skin={"Dino Knit","A hand-knit square with a scarf-wearing dinosaur and trim in colors that should never meet."},
        bullet={"Pom-Pom","A shaggy pom-pom of orange, teal, mustard and raspberry wool."},
        tracer={"Dropped Stitches","A row of clashing stitches coming undone into a loose strand."},
        card={"Grandma's Finest","Plum wool with two knitted dinosaurs facing off between striped borders."},
    },
    tracer=function(k)
        local wool={"f0702a","1fa6a0","f0b92e","d92f55"}
        local n,m=k:count(7,4),k:count(10,4);local stitches,strand={},{}
        for i=1,m do strand[i]=k:box("f0702a",true) end
        for i=1,n do stitches[i]=k:sprite("stitch",wool[(i-1)%4+1]) end
        return function(_,w,h)
            for i,f in stitches do k.put(f,w*(1-(i-.2)/n*.6),h/2,h*.95,h*1.05,90,1) end
            for i,f in strand do
                local a,b=.58+(i-1)/m*.42,.58+i/m*.42
                k.line(f,w*(1-a),h/2+(i%2*2-1)*h*.22,w*(1-b),h/2-(i%2*2-1)*h*.22,h*.12,1)
            end
        end
    end,
}
