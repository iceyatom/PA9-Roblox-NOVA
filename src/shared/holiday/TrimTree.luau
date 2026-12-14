-- Trim the Tree: scissor snips of green paper with cut-out ornaments riding between them.
return {key="trim_tree",name="Trim the Tree",rarity="Uncommon",color="1b8283",length=2.8,fps=7,
    sheets={art="rbxassetid://103347261803150",card="rbxassetid://117265209565063"},
    cells={skin={"art",0,0,256,4,8},bullet={"art",0,512,192,4,8},bauble={"art",768,512,128,1,1},star={"art",896,512,128,1,1},snip={"art",768,640,128,1,1}},
    pieces={
        skin={"Paper Fir","A fir tree cut from four sheets of teal paper. Its tangerine ornaments swing on real threads."},
        bullet={"Layered Rosette","A paper rosette that tips from side to side."},
        tracer={"Scissor Trail","Snipped paper boughs that shrink behind the shot, strung with swinging ornaments."},
        card={"Cut-Paper Woods","Four trimmed trees on layered paper hills, with paper stars turning overhead."},
    },
    tracer=function(k)
        local n=k:count(9,4);local snips,charms={},{}
        for i=n,1,-1 do snips[i]=k:sprite("snip") end
        for i=1,k:count(4,1) do charms[i]=k:sprite(i%2==0 and "star" or "bauble") end
        return function(t,w,h)
            for i,f in snips do local u=(i-.4)/n;k.put(f,w*(1-u),h/2,h*(1.25-.85*u),h*(1.5-.9*u),90+math.sin(t*2-i*.7)*9,1) end
            for i,f in charms do
                local u=(i*2-.9)/n
                k.put(f,w*(1-u)+math.sin(t*3+i)*h*.10,h/2+h*(.62-.3*u),h*(.62-.3*u),nil,math.sin(t*3+i)*24,1)
            end
        end
    end,
    card=function(k)
        local stars={}
        for i=1,5 do stars[i]=k:sprite("star") end
        return function(t,w,h)
            for i,f in stars do
                k.put(f,w*(.30+i*.072),h*(.17+.05*(i%2))+math.sin(t*.8+i)*h*.02,h*(.07+.03*(i%2)),nil,math.sin(t*.9+i*1.4)*35,.85)
            end
        end
    end,
}
