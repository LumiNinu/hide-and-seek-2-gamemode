-- RMB opens a HUD overlay, leaving mouse look and the victim struggle intact.
local ink=Color(228,224,215);local dim=Color(120,118,114);local lastScale=0
local menuAmount=0;local lastStep=0;local stepAt=0
local rows={{choice=1,label="Weapon Execution"},{choice=3,label="Bloodthirsty Execution"},{choice=2,label="Bare Handed"},{choice=4,label="Finishing Execution"}}
local function holding(p)
    return IsValid(p) and p:Alive() and not p:GetNW2Bool("HK.Victim",false)
        and p:GetNW2Int("HK.Phase",0)==1 and IsValid(p:GetNW2Entity("HK.ActionWeapon"))
end
function HalloweenKnifeExecutionMenuHeld(p)
    return holding(p) and input.IsMouseDown(MOUSE_RIGHT) and not gui.IsGameUIVisible()
        and not gui.IsConsoleVisible() and not IsValid(vgui.GetKeyboardFocus()) and not HalloweenKnifeHuntChat
end
local function mouse(x,y,s)
    draw.NoTexture();surface.SetDrawColor(ink)
    for i=0,47 do
        local a,b=i*math.pi/24,(i+1)*math.pi/24
        surface.DrawPoly({{x=x+math.cos(a)*20*s,y=y+math.sin(a)*20*s},{x=x+math.cos(b)*20*s,y=y+math.sin(b)*20*s},
            {x=x+math.cos(b)*16.5*s,y=y+math.sin(b)*16.5*s},{x=x+math.cos(a)*16.5*s,y=y+math.sin(a)*16.5*s}})
    end
    draw.RoundedBox(8*s,x-8*s,y-13*s,16*s,26*s,ink)
    draw.RoundedBox(7*s,x-6.5*s,y-11.5*s,13*s,23*s,Color(6,7,8))
    draw.RoundedBox(2*s,x+s,y-10*s,4.5*s,9*s,ink)
    surface.SetDrawColor(ink);surface.DrawLine(x,y-15*s,x,y-6*s)
end
function HalloweenKnifeDrawExecutionHUD(p)
    if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()then return end
    if not holding(p)then menuAmount=0;lastStep=0;return end
    local cv=GetConVar("halloween_knife_hud_scale")
    local s=HalloweenKnifeHUDScale and HalloweenKnifeHUDScale() or math.Clamp(math.min(ScrW()/1280,ScrH()/720)*(cv and cv:GetFloat() or 1)*.76,.45,1.6)
    s=math.min(s*.90,ScrW()/440,ScrH()/320)
    if math.abs(s-lastScale)>.001 then
        lastScale=s
        surface.CreateFont("HK.ExecutionLabel",{font="Tahoma",size=math.floor(15*s),weight=500,antialias=true,extended=true})
        surface.CreateFont("HK.ExecutionDigit",{font="Tahoma",size=math.floor(21*s),weight=800,antialias=true,extended=true})
        surface.CreateFont("HK.ExecutionHint",{font="Tahoma",size=math.max(10,math.floor(11*s)),weight=600,antialias=true,extended=true})
    end
    local width=400*s;local x=(ScrW()-width)*.5;local y=math.min(ScrH()*.67,ScrH()-(#rows*42+40)*s)
    local open=HalloweenKnifeExecutionMenuHeld(p)
    menuAmount=Lerp(1-math.exp(-26*RealFrameTime()),menuAmount,open and 1 or 0)
    y=y+(1-menuAmount)*10*s
    local key=HalloweenKnifeGrabKeyName and HalloweenKnifeGrabKeyName(p) or "F"
    mouse(x+width*.5,y-23*s,s)
    if not open and menuAmount<.08 then
        draw.SimpleText(HS2_TR("ЛКМ — УДАР   |   УДЕРЖИВАЙ ПКМ — КАЗНИ", "LMB — STAB   |   HOLD RMB — EXECUTIONS", "M1 — APUNHALAR   |   SEGURAR M2 — EXECUÇÕES", "CLIC IZQ. — APUÑALAR   |   MANTENER CLIC DER. — EJECUCIONES"),"HK.ExecutionHint",x+width*.5,y,ink,TEXT_ALIGN_CENTER)
        draw.SimpleText(key.." — RELEASE","HK.ExecutionHint",x+width*.5,y+24*s,ink,TEXT_ALIGN_CENTER)
        return
    end
    local choice=p:GetNW2Int("HK.ExecutionChoice",0);local step=p:GetNW2Int("HK.QTEStep",1)
    if step~=lastStep then lastStep=step;stepAt=CurTime()end
    local flash=math.max(0,1-(CurTime()-stepAt)/.18)
    local ready=CurTime()-p:GetNW2Float("HK.Start",0)>=.35
    local H=HalloweenKnifeHunt;local w=p:GetNW2Entity("HK.ActionWeapon")
    for row,def in ipairs(rows)do
        local rowY=y+(row-1)*37*s+(1-menuAmount)*(row-1)*5*s
        local allowed=not H or H.FinisherAllowed(p,w:GetNW2Entity("HK.Target"),def.choice)
        local selected=choice==def.choice;local active=ready and allowed and (choice==0 or selected)
        local base=active and ink or dim
        local color=Color(base.r,base.g,base.b,255*menuAmount)
        draw.RoundedBox(0,x,rowY,width,32*s,Color(2,3,4,222*menuAmount))
        draw.SimpleText(def.label,"HK.ExecutionLabel",x+10*s,rowY+16*s,color,0,TEXT_ALIGN_CENTER)
        if not allowed then
            draw.SimpleText(def.choice==3 and "BLOODTHIRST III" or "STALK I REQUIRED","HK.ExecutionHint",x+300*s,rowY+16*s,Color(dim.r,dim.g,dim.b,255*menuAmount),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        else
            local sequence=p:GetNW2String("HK.ExecutionRow"..def.choice,"")
            for i=1,#sequence do
                local keyX=x+(220+(i-1)*34)*s
                local done=selected and i<step
                local fill=done and Color(100+45*flash,97+43*flash,92+40*flash,255*menuAmount) or color
                draw.RoundedBox(3*s,keyX,rowY+5*s,23*s,23*s,fill)
                draw.SimpleText(sequence:sub(i,i),"HK.ExecutionDigit",keyX+11.5*s,rowY+16*s,Color(9,9,10,255*menuAmount),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
                if active and i==(selected and step or 1)then
                    draw.NoTexture();surface.SetDrawColor(color)
                    surface.DrawPoly({{x=keyX+6*s,y=rowY-7*s},{x=keyX+17*s,y=rowY-7*s},{x=keyX+11.5*s,y=rowY-1*s}})
                end
            end
        end
        if selected then
            local fraction=math.Clamp((p:GetNW2Float("HK.QTEUntil",0)-CurTime())/5,0,1)
            draw.RoundedBox(0,x,rowY+31*s,width*fraction,s,ink)
        end
    end
    draw.SimpleText(ready and "HOLD RMB + TYPE A ROW WITH 1–4" or "SECURING GRAB…","HK.ExecutionHint",x,y+(#rows*37+12+(1-menuAmount)*(#rows-1)*5)*s,ink)
    draw.SimpleText(key.." — RELEASE","HK.ExecutionHint",x+width,y+(#rows*37+12+(1-menuAmount)*(#rows-1)*5)*s,ink,TEXT_ALIGN_RIGHT)
end
