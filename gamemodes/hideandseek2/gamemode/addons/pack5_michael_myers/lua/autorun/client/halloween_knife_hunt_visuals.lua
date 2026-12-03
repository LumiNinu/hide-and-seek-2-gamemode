-- Original Halloween UI textures; only layout and key prompts are adapted for GMod.
local scaleCV=CreateClientConVar("halloween_knife_hud_scale","1",true,false,"Hunt HUD scale",.7,1.3)
local materials={}
for _,name in ipairs({"sense","focus","pulse","reality","blackout","reticle","reticle_glow","critical_target",
    "arrow","civilian","townsfolk","blood_mask","blood_fill","blood_lerp","blood0","blood1","blood2","blood3","stalk1","stalk2","stalk3","sense_vignette"})do
    materials[name]=Material("halloween/ui/hunt/"..name..".png","smooth")
end
for _,name in ipairs({"shape","shape_dash","grab","attack_knife"})do materials[name]=Material("halloween/ui/"..name..".png","smooth")end
local ink=Color(224,220,209);local muted=Color(121,116,108);local red=Color(137,18,18);local mint=Color(142,255,224)
local function tex(name,x,y,w,h,color)
    surface.SetMaterial(materials[name]);surface.SetDrawColor(color or ink);surface.DrawTexturedRect(x-w*.5,y-h*.5,w,h)
end
function HalloweenKnifeHUDScale()
    return math.Clamp(math.min(ScrW()/1280,ScrH()/720)*scaleCV:GetFloat()*.76,.45,1.6)
end
local lastScale=0;local scale=1
local function updateScale()
    scale=HalloweenKnifeHUDScale()
    if math.abs(scale-lastScale)<.001 then return end
    lastScale=scale
    surface.CreateFont("HK.HuntHealth",{font="Tahoma",size=math.max(16,math.floor(25*scale)),weight=700,antialias=true})
    surface.CreateFont("HK.HuntKey",{font="Tahoma",size=math.max(10,math.floor(12*scale)),weight=800,antialias=true})
    surface.CreateFont("HK.HuntSmall",{font="Tahoma",size=math.max(9,math.floor(10*scale)),weight=500,antialias=true})
    surface.CreateFont("HK.HuntName",{font="Tahoma",size=math.max(12,math.floor(15*scale)),weight=600,antialias=true})
end
local function label(text,x,y,color,font)
    draw.SimpleText(text,font or "HK.HuntSmall",x,y,color or ink,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
end
local warningSize
function HalloweenKnifeDrawNotice(text,icon,y)
    local s=math.Clamp(math.min(ScrW()/1280,ScrH()/720),.65,1.6)
    local size=math.floor(22*s)
    if warningSize~=size then warningSize=size;surface.CreateFont("HK.HuntWarning",{font="Tahoma",size=size,weight=800,antialias=true})end
    local x=ScrW()*.5;y=y or ScrH()*.82
    if icon~=false then tex(icon or "sense",x,y-29*s,38*s,38*s,Color(220,185,175))end
    draw.SimpleText(text,"HK.HuntWarning",x,y,Color(235,213,204),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
end
local function keyChip(text,x,y,alpha)
    surface.SetFont("HK.HuntKey")
    local width=math.max(17*scale,surface.GetTextSize(text)+7*scale)
    x=math.Clamp(x,width*.5+8*scale,ScrW()-width*.5-8*scale)
    draw.RoundedBox(2*scale,x-width*.5,y-9*scale,width,18*scale,Color(216,212,204,alpha or 230))
    label(text,x,y,Color(20,20,22,255),"HK.HuntKey")
end
local function mouse(x,y,button,alpha)
    local c=Color(224,220,209,alpha or 240)
    draw.RoundedBox(5*scale,x-5*scale,y-9*scale,10*scale,17*scale,c)
    draw.RoundedBox(4*scale,x-4*scale,y-8*scale,8*scale,15*scale,Color(12,13,17))
    if button~=0 then draw.RoundedBox(1*scale,x+(button==2 and .6 or -3.6)*scale,y-7*scale,3*scale,5*scale,c)end
    surface.SetDrawColor(c);surface.DrawLine(x,y-13*scale,x,y-6*scale)
end
local function bindChip(id,x,y)
    local code=HalloweenKnifeHuntKeyCode and HalloweenKnifeHuntKeyCode(id)
    if code==MOUSE_LEFT or code==MOUSE_RIGHT then mouse(x,y,code==MOUSE_RIGHT and 2 or 1)
    elseif code==MOUSE_MIDDLE then
        mouse(x,y,0);draw.RoundedBox(scale,x-scale,y-9*scale,2*scale,7*scale,ink)
    else keyChip(HalloweenKnifeHuntKeyName and HalloweenKnifeHuntKeyName(id) or "?",x,y)end
end
local function diamond(x,y,r,fill,border)
    draw.NoTexture();surface.SetDrawColor(fill)
    surface.DrawPoly({{x=x,y=y-r},{x=x+r,y=y},{x=x,y=y+r},{x=x-r,y=y}})
    surface.SetDrawColor(border)
    surface.DrawLine(x,y-r,x+r,y);surface.DrawLine(x+r,y,x,y+r)
    surface.DrawLine(x,y+r,x-r,y);surface.DrawLine(x-r,y,x,y-r)
end
local trig={}
for i=0,64 do local a=math.rad(i/64*360-90);trig[i]={math.cos(a),math.sin(a)}end
-- Reuse vertices: the HUD should not allocate hundreds of tables every frame.
local ringQuad={{},{},{},{}}
local function ring(x,y,r,thickness,fraction,color,rotation)
    fraction=math.Clamp(fraction,0,1);if fraction<=0 then return end
    draw.NoTexture();surface.SetDrawColor(color)
    local count=math.ceil(fraction*64)
    local angle=math.rad(rotation or 0);local cosine,sine=math.cos(angle),math.sin(angle)
    local inner=r-thickness
    for i=0,count-1 do
        local a,b=trig[i],trig[i+1]
        local ax,ay=a[1]*cosine-a[2]*sine,a[1]*sine+a[2]*cosine
        local bx,by=b[1]*cosine-b[2]*sine,b[1]*sine+b[2]*cosine
        if i==count-1 then local t=math.rad(fraction*360-90)+angle;bx,by=math.cos(t),math.sin(t)end
        ringQuad[1].x=x+ax*r;ringQuad[1].y=y+ay*r
        ringQuad[2].x=x+bx*r;ringQuad[2].y=y+by*r
        ringQuad[3].x=x+bx*inner;ringQuad[3].y=y+by*inner
        ringQuad[4].x=x+ax*inner;ringQuad[4].y=y+ay*inner
        surface.DrawPoly(ringQuad)
    end
end
local function texturedFill(name,x,y,size,fraction)
    if fraction<=0 then return end
    surface.SetMaterial(materials[name]);surface.SetDrawColor(color_white)
    local vertices={{x=x,y=y,u=.5,v=.5}};local r=size*.5
    for i=0,math.ceil(fraction*64)do
        local a=math.rad(math.min(i/64,fraction)*360-90)
        vertices[#vertices+1]={x=x+math.cos(a)*r,y=y+math.sin(a)*r,u=.5+math.cos(a)*.5,v=.5+math.sin(a)*.5}
    end
    -- A partial radial fan is split into triangles; no concave DrawPoly polygon.
    for i=2,#vertices-1 do surface.DrawPoly({vertices[1],vertices[i],vertices[i+1]})end
end
local function ability(p,H,slot,x,y)
    local def=H.Loadout(p,slot);local remaining=def and math.max(0,p:GetNW2Float("HK.CD."..def.id,0)-CurTime()) or 0
    if HalloweenKnifeOptions.NoCooldowns:GetBool()then remaining=0 end
    local blocked=p:GetNW2Bool("HK.Shape",false) and (not def or def.id~="reality")
        or IsValid(p:GetNW2Entity("HK.ActionWeapon"))
    local available=def and remaining<=0 and not blocked
    diamond(x,y,34*scale,Color(5,6,9,225),available and Color(100,93,80,190) or Color(51,49,48,160))
    if def then tex(def.id,x,y,44*scale,44*scale,available and ink or Color(118,113,106,125))end
    if remaining>0 then
        ring(x,y,26*scale,1.5*scale,(HalloweenKnifeOptions.NoCooldowns:GetBool() and 0 or remaining/math.max(.001,H.Cooldown(p,def.cooldown))),Color(188,181,169,140))
        draw.RoundedBox(3*scale,x-16*scale,y-9*scale,32*scale,18*scale,Color(4,6,10,205))
        label(tostring(math.ceil(remaining)),x,y,ink,"HK.HuntKey")
    end
    bindChip("ability"..slot,x,y+38*scale)
end

local senseFade=0
local function drawMask()
	surface.SetMaterial(materials.sense_vignette)
	surface.SetDrawColor(255, 255, 255, 255 * senseFade)
	surface.DrawTexturedRect(0, -ScrH() * 0.04, ScrW(), ScrH() * 1.08)
end
local signals={}
net.Receive("HK.SenseSignals",function()
    local now=CurTime()
    for _=1,net.ReadUInt(4)do
        local pos=net.ReadVector();local strength=net.ReadFloat()
        if #signals>=24 then table.remove(signals,1)end
        signals[#signals+1]={pos=pos,strength=math.Clamp(strength,0,1),at=now}
    end
end)
local function glowRing(x,y,r,alpha,fill)
    -- Texture quads keep the cost bounded even with several moving noise signals.
    tex("blood_mask",x,y,r*3.3,r*3.3,Color(47,226,188,alpha*.8))
    tex("reticle",x,y,r*2,r*2,Color(178,255,237,alpha))
    tex("reticle",x,y,r*2+2*scale,r*2+2*scale,Color(80,255,220,alpha*.35))
    if fill and fill>0 then ring(x,y,r+4*scale,2.5*scale,fill,Color(230,255,248,alpha))end
end
local function drawSignals()
    for i=#signals,1,-1 do
        local s=signals[i];local age=CurTime()-s.at
        if age>1.25 then table.remove(signals,i)
        else
            local pos=s.pos:ToScreen()
            if pos.visible then glowRing(pos.x,pos.y,(12+age*42)*scale*s.strength,(1-age/1.25)*150*s.strength)end
        end
    end
end
local lastTarget;local stalkAmount=0
local criticalIndex,criticalBorn,criticalFill=0,0,0
local function focusPoint(x,y,fill)
    local grow=math.Clamp((CurTime()-criticalBorn)/.24,0,1);grow=1-(1-grow)^3
    local pulse=math.sin(CurTime()*4.5)*.5
    local radius=(7+4.5*grow+pulse)*scale
    ring(x,y,radius,radius,1,Color(math.floor(180*fill),math.floor(55*fill),math.floor(47*fill),235))
    ring(x,y,radius+scale,1.2*scale,1,ink)
    ring(x,y,(16-3*fill)*scale,1.8*scale,math.max(.12,fill),Color(230,220,209,90+fill*165),CurTime()*90)
end
local markerSight=setmetatable({}, {__mode="k"})
local function drawKnownStages(p,H)
    local count=0
    for target,mark in pairs(H.Marks or {})do
        if count>=16 then break end
        if IsValid(target) and target:Health()>0 and mark.tier>0 and not target:GetNW2Bool("HK.Shape",false)then
            local pos=H.CriticalPosition(target,1);local screen=pos:ToScreen()
            if screen.visible then
                local sight=markerSight[target]
                if not sight or CurTime()>=sight.at then
                    local tr=util.TraceLine({start=p:EyePos(),endpos=pos,filter=p,mask=MASK_VISIBLE})
                    sight={at=CurTime()+.15,visible=not tr.Hit or tr.Entity==target};markerSight[target]=sight
                end
                if sight.visible then
                    count=count+1
                    local tier=math.max(1,mark.tier)
                    tex("stalk"..tier,screen.x,screen.y-16*scale,43*scale,43*scale,Color(224,216,199,210))


                end
            end
        end
    end
end
local function drawStalk(p,H)
    local target=p:GetNW2Entity("HK.StalkTarget")
    if target~=lastTarget then stalkAmount=p:GetNW2Float("HK.StalkProgress",0);criticalIndex=0;lastTarget=target end
    local interp=1-math.exp(-12*RealFrameTime())
    stalkAmount=Lerp(interp,stalkAmount,p:GetNW2Float("HK.StalkProgress",0))
    drawSignals()
    if IsValid(target) and target:Health()>0 and not target:GetNW2Bool("HK.Shape",false)then
        local mins,maxs=target:OBBMins(),target:OBBMaxs()
        local top=target:LocalToWorld(Vector(0,0,maxs.z+9)):ToScreen()
        local chest=H.CriticalPosition(target,1):ToScreen()
        if chest.visible and top.visible then
            local tier=H.Tier(p:GetNW2Float("HK.StalkProgress",0))
            diamond(top.x,top.y-18*scale,10*scale,Color(0,0,0,30),Color(180,176,166,190))
            local name=target:IsPlayer() and target:Nick() or language.GetPhrase(target:GetClass())
            label(name,top.x,top.y+4*scale,Color(205,185,154),"HK.HuntName")
            if tier>0 then tex("stalk"..tier,chest.x+21*scale,chest.y-19*scale,52*scale,52*scale)end
            local index=p:GetNW2Int("HK.CriticalIndex",0)
            if index>0 and tier<3 then
                local point=H.CriticalPosition(target,index):ToScreen()
                if point.visible then
                    if criticalIndex~=index then criticalIndex=index;criticalBorn=CurTime();criticalFill=0 end
                    criticalFill=Lerp(interp,criticalFill,p:GetNW2Float("HK.CriticalProgress",0))
                    focusPoint(point.x,point.y,criticalFill)
                end
            end
        end
    end
    local age=CurTime()-p:GetNW2Float("HK.CriticalPopAt",-10)
    if age>=0 and age<.7 then
        local pos=p:GetNW2Vector("HK.CriticalPopPosition"):ToScreen()
        if pos.visible then glowRing(pos.x,pos.y,(20+age*105)*scale,255*(1-age/.7))end
    end
    local cx,cy=ScrW()*.5,ScrH()*.5
    -- Server flag also works when a distant target is outside client entity transmission.
    local hasTarget=p:GetNW2Bool("HK.StalkHasTarget",H.Actor(target) or false)
    local tier=hasTarget and H.Tier(p:GetNW2Float("HK.StalkProgress",0)) or 0
    ring(cx,cy,9*scale,1.6*scale,1,ink)
    if hasTarget then
        local progress=tier==3 and 1 or (stalkAmount%100)/100
        -- One blue arc, with a small moving segment even at the start of a stage.
        ring(cx,cy,13*scale,2*scale,math.max(.10,progress),Color(180,194,247,235),CurTime()*45)
    end
    if hasTarget then
        for i=1,3 do tex("arrow",cx+(i-2)*8*scale,cy+24*scale,6*scale,11*scale,i<=tier and red or ink)end
    end
    tex("focus",cx-15*scale,ScrH()*.68,28*scale,28*scale)
    mouse(cx+15*scale,ScrH()*.68,2)
end
local bloodAmount=0
local shapeEnding,shapeDuration,shapeFill=0,1,1
local staminaFill=1
local chargeFills={1,1,1}
function HalloweenKnifeDrawHuntHUD(p)
    if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()then return end
    local H=HalloweenKnifeHunt;if not H or not H.Weapon(p)then senseFade=0;signals={};return end
    updateScale()
    local sense=p:GetNW2Bool("HK.Sense",false);local active=p:GetNW2Bool("HK.Shape",false)
    senseFade=HalloweenKnifeSenseBlend and HalloweenKnifeSenseBlend() or Lerp(1-math.exp(-12*RealFrameTime()),senseFade,sense and 1 or 0)
    if senseFade>.01 then drawMask()end
    if sense then drawStalk(p,H)else signals={};drawKnownStages(p,H)end
    local y=ScrH()-78*scale;local right=ScrW()-61*scale
    ability(p,H,1,right-40*scale,y-40*scale)
    ability(p,H,2,right-82*scale,y+3*scale)
    ability(p,H,3,right+2*scale,y+3*scale)
    local sx=right-231*scale
    local ready=HalloweenKnifeShapeReady and HalloweenKnifeShapeReady(p)
    local ending=p:GetNW2Float("HK.ShapeNext",0)
    local shapeCD=HalloweenKnifeOptions.NoCooldowns:GetBool() and 0 or math.max(0,ending-CurTime())
    local ease=1-math.exp(-12*RealFrameTime())
    if ending~=shapeEnding then
        shapeEnding=ending;shapeDuration=math.max(1,shapeCD)
        shapeFill=shapeCD>0 and 0 or 1
    end
    shapeFill=Lerp(ease,shapeFill,1-math.Clamp(shapeCD/shapeDuration,0,1))
    diamond(sx,y,29*scale,active and Color(209,207,199,225) or Color(7,7,10,220),ready and muted or Color(73,32,30))
    tex("shape",sx,y,43*scale,43*scale,active and Color(18,19,21) or (ready and ink or Color(128,40,40)))
    if shapeCD>0 and not active then
        ring(sx,y,24*scale,2*scale,1,Color(69,47,46,130))
        ring(sx,y,24*scale,2*scale,shapeFill,Color(224,220,209,220))
    end
    keyChip(HalloweenKnifeShapeKeyName and HalloweenKnifeShapeKeyName() or "Q",sx,y+33*scale)
    if shapeCD>0 and not active then label(string.format("%.1f",shapeCD),sx,y-39*scale,ink,"HK.HuntKey")end
    local kx=sx+67*scale
    diamond(kx,y,29*scale,sense and Color(208,203,191,240) or Color(15,3,5,220),sense and ink or Color(94,35,32))
    tex("sense",kx,y,40*scale,40*scale,sense and Color(20,20,21) or ink)
    bindChip("sense",kx,y+34*scale)
    local ax=sx-79*scale;local attackAlpha=(active or sense) and 70 or 230
    tex("attack_knife",ax,y,70*scale,31*scale,Color(224,220,209,attackAlpha))
    mouse(ax-14*scale,y+32*scale,1,attackAlpha);mouse(ax+14*scale,y+32*scale,2,attackAlpha)
    local grabY=y-111*scale
    tex("grab",right+10*scale,grabY,26*scale,26*scale,active and muted or ink)
    keyChip(HalloweenKnifeGrabKeyName and HalloweenKnifeGrabKeyName(p) or "F",right+41*scale,grabY)
    if active then
        -- Reference layout: the three blue dash charges above a neutral sprint bar.
        local width=144*scale;local bx=ScrW()*.5-width*.5;local by=ScrH()*.76
        draw.RoundedBox(scale,bx,by,width,4*scale,Color(43,45,50,210))
        staminaFill=Lerp(ease,staminaFill,math.Clamp(p:GetNW2Float("HK.ShapeStamina",100)/100,0,1))
        draw.RoundedBox(scale,bx,by,width*staminaFill,4*scale,ink)
        local charges=p:GetNW2Int("HK.ShapeCharges",3)
        local recharge=p:GetNW2Float("HK.ShapeRecharge",0)
        local duration=HalloweenKnifeShapeConfig and HalloweenKnifeShapeConfig.dashRecharge or 5
        for i=1,3 do
            local target=i<=charges and 1 or (i==charges+1 and recharge>0 and math.Clamp(1-(recharge-CurTime())/duration,0,1) or 0)
            -- Spent charges clear immediately; recovery fills continuously.
            chargeFills[i]=target<chargeFills[i] and target or Lerp(ease,chargeFills[i],target)
            local x=bx+(i-1)*49*scale
            draw.RoundedBox(scale,x,by-12*scale,44*scale,6*scale,Color(34,49,71))
            if chargeFills[i]>0 then draw.RoundedBox(scale,x,by-12*scale,44*scale*chargeFills[i],6*scale,Color(51,130,231))end
            if i==charges+1 and target>0 then
                draw.RoundedBox(scale,x+44*scale*chargeFills[i]-scale,by-12*scale,2*scale,6*scale,Color(157,203,255,180+math.sin(CurTime()*5)*55))
            end
        end
        keyChip(string.upper(input.LookupBinding("+jump") or "SPACE"),ScrW()*.5,by-34*scale)

    end
    local warning=(H.WarningUntil or 0)>CurTime() and H.Warning
    if warning and warning~="" and p:GetNW2Int("HK.Phase",0)==0 then HalloweenKnifeDrawNotice(warning,warning=="YOU ARE WATCHED" and "sense" or false)end
    if p:GetNWString("HS2_CharID","")=="Michael_Myers" then return end
    local bx,by=74*scale,ScrH()-112*scale
    bloodAmount=Lerp(1-math.exp(-9*RealFrameTime()),bloodAmount,p:GetNW2Float("HK.Blood",0))
    tex("blood_lerp",bx,by,104*scale,104*scale)
    texturedFill("blood_fill",bx,by,104*scale,bloodAmount/300)
    tex("blood"..H.BloodTier(p),bx,by,51*scale,51*scale)
    -- Separate health ring, with no overlap with Bloodthirst or the stock HUD.
    if not HalloweenKnifeHUDVisible("health")then return end
    local hx=bx+116*scale
    local health=math.max(0,p:Health())
    local maximum=math.max(1,p.GetMaxHealth and p:GetMaxHealth() or 100)
    local fraction=math.Clamp(health/maximum,0,1)
    ring(hx,by,37*scale,5*scale,1,Color(43,39,38,215))
    ring(hx,by,37*scale,5*scale,fraction,fraction<=.25 and Color(190,42,37) or ink)
    local number=health>=10000 and (string.format("%.1f",health/1000):gsub("%.0$","").."k") or tostring(math.floor(health))
    label(number,hx,by-4*scale,Color(255,255,255),"HK.HuntHealth")
    label("HP",hx,by+17*scale,Color(255,255,255),"HK.HuntSmall")
end
hook.Add("HUDShouldDraw","HalloweenKnife.StalkCleanHUD",function(name)
    local p=LocalPlayer()
    if IsValid(p) and HalloweenKnifeHunt.Weapon(p) and (name=="CHudSquadStatus" or name=="CHudHealth")then return false end
    if IsValid(p) and p:GetNW2Bool("HK.Sense",false) and (name=="CHudCrosshair" or name=="CHudAmmo" or name=="CHudSecondaryAmmo")then return false end
end)
hook.Add("HUDDrawTargetID","HalloweenKnife.StalkTargetName",function()
    local p=LocalPlayer();if IsValid(p) and p:GetNW2Bool("HK.Sense",false)then return false end
end)
