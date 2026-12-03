-- Client inputs request actions; progression, QTE and cooldowns are server-owned.
local H
local showStalkWarning=CreateClientConVar("halloween_knife_stalk_warning","1",true,false,"Show the victim stalking warning",0,1)
local bindings={
    {id="sense",name=HS2_TR and HS2_TR("Чутьё убийцы","Killer Sense") or "Killer Sense",key=MOUSE_MIDDLE},
    {id="ability1",name=HS2_TR and HS2_TR("Способность первого слота","Ability slot 1") or "Ability slot 1",key=KEY_Z},
    {id="ability2",name=HS2_TR and HS2_TR("Способность второго слота","Ability slot 2") or "Ability slot 2",key=KEY_X},
    {id="ability3",name=HS2_TR and HS2_TR("Способность третьего слота","Ability slot 3") or "Ability slot 3",key=KEY_C}
}
for _,b in ipairs(bindings)do b.cv=CreateClientConVar("halloween_knife_"..b.id.."_key",tostring(b.key),true,false)end
local slots={}
for i=1,3 do slots[i]=CreateClientConVar("halloween_knife_ability_slot"..i,tostring(i),true,true)end
local function readyInput()
    return not gui.IsGameUIVisible() and not gui.IsConsoleVisible() and not IsValid(vgui.GetKeyboardFocus())
        and not HalloweenKnifeHuntChat
end
hook.Add("StartChat","HalloweenKnife.HuntChat",function()HalloweenKnifeHuntChat=true end)
hook.Add("FinishChat","HalloweenKnife.HuntChat",function()HalloweenKnifeHuntChat=false end)
local function down(key)
    if key>=MOUSE_FIRST and key<=MOUSE_LAST then return input.IsMouseDown(key)end
    return input.IsKeyDown(key)
end
local function keyName(key)return string.upper(input.GetKeyName(key) or "?")end
local function configured(b)return math.Clamp(b.cv:GetInt(),1,255)end
function HalloweenKnifeHuntKeyCode(id)
    for _,b in ipairs(bindings)do if b.id==id then return configured(b)end end
end
function HalloweenKnifeHuntKeyName(id)
    return keyName(HalloweenKnifeHuntKeyCode(id) or 0)
end
local function enabled(p,i)
    return i==1 or (HalloweenKnifeHunt and HalloweenKnifeHunt.Loadout(p,i-1)~=nil)
end
hook.Add("Think","HalloweenKnife.HuntClient",function()
    H=HalloweenKnifeHunt;if not H then return end
    local p=LocalPlayer();if not IsValid(p)then return end
    local active=H.Weapon(p)
    for i,b in ipairs(bindings)do
        local pressed=down(configured(b))
        if pressed and not b.wasDown and active and enabled(p,i) and readyInput()then
            net.Start("HK.HuntAction");net.WriteUInt(i-1,3);net.SendToServer()
        end
        b.wasDown=pressed
    end

end)
hook.Add("PlayerBindPress","HalloweenKnife.HuntConsumeBind",function(p,bind,pressed,code)
    if not HalloweenKnifeHunt or not HalloweenKnifeHunt.Weapon(p) or not readyInput()then return end
    for i,b in ipairs(bindings)do if enabled(p,i) and code==configured(b)then return true end end
    if p:GetNW2String("HK.QTESequence","")~="" and string.match(bind,"^slot[1-4]$")then return true end
    -- StartCommand reads RMB before removing attacks; keep +attack2 in the command.
end)
hook.Add("ContextMenuOpen","HalloweenKnife.AbilityContextMenu",function()
    if HalloweenKnifeHunt and HalloweenKnifeHunt.Weapon(LocalPlayer())then
        for i,b in ipairs(bindings)do if enabled(LocalPlayer(),i) and configured(b)==KEY_C and down(KEY_C)then return false end end
    end
end)

net.Receive("HK.HuntMarksV2",function()
    H=HalloweenKnifeHunt;if not H then return end
    H.Marks={}
    for _=1,net.ReadUInt(7)do
        local e=net.ReadEntity();local tier=net.ReadUInt(2);local ending=net.ReadFloat();local progress=net.ReadFloat()
        if IsValid(e)then H.Marks[e]={tier=tier,ending=ending,progress=progress}end
    end
end)
hook.Add("PreDrawHalos","HalloweenKnife.HuntMarks",function()
    H=HalloweenKnifeHunt;local p=LocalPlayer()
    if not H or not H.Weapon(p) or p:GetNW2Bool("HK.Shape",false)then return end
    if p:GetNW2Float("HK.PulseUntil",0)>CurTime()then return end
    local marked={};local target=p:GetNW2Entity("HK.StalkTarget")
    for e,r in pairs(H.Marks or {})do
        if r.tier>0 and e~=target and IsValid(e) and e:Health()>0 and r.ending>CurTime() and not e:GetNW2Bool("HK.Shape",false) and not (e:GetNW2Bool("HK.Victim",false) and e:GetNW2Int("HK.Phase",0)>=2)then marked[#marked+1]=e end
    end
    if #marked>0 then halo.Add(marked,Color(205,218,228),1,1,1,true,true)end
    if IsValid(target) and p:GetNW2Bool("HK.Sense",false) and not target:GetNW2Bool("HK.Shape",false) and not (target:GetNW2Bool("HK.Victim",false) and target:GetNW2Int("HK.Phase",0)>=2)then
        halo.Add({target},Color(218,205,182),1,1,1,true,false)
    end
end)
local focusFov=64
local senseBlend=0;local senseOn=false;local senseStart=0;local senseFrom=0
local function updateSenseBlend(p)
    local hunt = HalloweenKnifeHunt
    local valid = IsValid(p) and hunt and hunt.Weapon(p) and not p:InVehicle()
        and not p:GetNW2Bool("HK.Shape", false) and p:GetNW2Int("HK.Phase", 0) == 0
    if not valid then
        senseBlend, senseOn, senseFrom = 0, false, 0
        return 0
    end
    local active = p:GetNW2Bool("HK.Sense", false)
    if active ~= senseOn then senseOn = active; senseStart = RealTime(); senseFrom = senseBlend end
    local t = math.Clamp((RealTime() - senseStart) / 0.18, 0, 1)
    t = t * t * (3 - 2 * t)
    senseBlend = Lerp(t, senseFrom, active and 1 or 0)
    return senseBlend
end
function HalloweenKnifeSenseBlend() return updateSenseBlend(LocalPlayer()) end
function HalloweenKnifeSenseView(p,origin,angles,fov,zfar,base)
    updateSenseBlend(p)
    if not base or senseBlend<=.001 then return end
    focusFov=Lerp(1-math.exp(-12*RealFrameTime()),focusFov,p.HKFocus and 40 or 64)
    return {origin=LerpVector(senseBlend,base.origin,origin),angles=angles,
        fov=Lerp(senseBlend,base.fov,focusFov),znear=2,zfar=zfar,drawviewer=senseBlend<.97}
end
hook.Add("RenderScreenspaceEffects","HalloweenKnife.HuntScreen",function()
    local p=LocalPlayer();if not IsValid(p)then return end
    if p:GetNW2Bool("HK.InBlackout",false)then
        DrawColorModify({["$pp_colour_addr"]=0,["$pp_colour_addg"]=0,["$pp_colour_addb"]=.01,
            ["$pp_colour_brightness"]=-.16,["$pp_colour_contrast"]=1.08,["$pp_colour_colour"]=.45,
            ["$pp_colour_mulr"]=0,["$pp_colour_mulg"]=0,["$pp_colour_mulb"]=0})

    end
end)
local function bar(x,y,width,fraction,color)
    draw.RoundedBox(3,x,y,width,5,Color(35,37,41,220))
    draw.RoundedBox(3,x,y,width*math.Clamp(fraction,0,1),5,color)
end
local struggleSize
hook.Add("HUDPaint","HalloweenKnife.HuntHUD",function()
    if HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()then return end
    H=HalloweenKnifeHunt;local p=LocalPlayer();if not H or not IsValid(p)then return end
    if HalloweenKnifeDrawHuntHUD then HalloweenKnifeDrawHuntHUD(p)end
    if math.max(p:GetNW2Float("HK.PressureUntil",0),p:GetNW2Float("HK.StalkedUntil",0))>CurTime() and not H.Weapon(p) and p:GetNW2Int("HK.Phase",0)==0 then
        local tier=p:GetNW2Int("HK.PressureTier",0)
        if showStalkWarning:GetBool() and HalloweenKnifeDrawNotice then HalloweenKnifeDrawNotice("YOU ARE BEING STALKED"..(tier>0 and "  "..tier or ""),tier>0 and "stalk"..tier or "sense")end
        bar(ScrW()/2-85,ScrH()*.82+22,170,p:GetNW2Float("HK.PressureStamina",100)/100,color_white)
    end
    if HalloweenKnifeDrawExecutionHUD then HalloweenKnifeDrawExecutionHUD(p)end
    if p:GetNW2Bool("HK.Victim",false) and p:GetNW2Int("HK.Phase",0)==1 then
        local s=math.Clamp(math.min(ScrW()/1280,ScrH()/720),.65,1.5)
        local x,y=ScrW()*.5,math.min(ScrH()*.74,ScrH()-106*s)
        local size=math.floor(24*s)
        if struggleSize~=size then struggleSize=size;surface.CreateFont("HK.Struggle",{font="Tahoma",size=size,weight=800,antialias=true})end
        local progress=math.Clamp(p:GetNW2Float("HK.Struggle",0),0,1)
        draw.NoTexture()
        for i=0,63 do
            local a,b=(i/64-.25)*math.pi*2,((i+1)/64-.25)*math.pi*2
            surface.SetDrawColor(i/64<progress and Color(235,227,215) or Color(50,44,43,210))
            surface.DrawPoly({{x=x+math.cos(a)*29*s,y=y+math.sin(a)*29*s},{x=x+math.cos(b)*29*s,y=y+math.sin(b)*29*s},
                {x=x+math.cos(b)*23*s,y=y+math.sin(b)*23*s},{x=x+math.cos(a)*23*s,y=y+math.sin(a)*23*s}})
        end
        local last=p:GetNW2Int("HK.StruggleLastKey",0)
        for i,key in ipairs({KEY_A,KEY_D})do
            local bx=x+(i==1 and -76 or 76)*s
            local nextKey=last==0 or (i==1 and last==6 or i==2 and last==5)
            local flash=p.HKStruggleTap==key and CurTime()-(p.HKStruggleTapAt or 0)<.12
            draw.RoundedBox(3*s,bx-19*s,y-20*s,38*s,40*s,flash and Color(170,35,30) or (nextKey and Color(232,225,214) or Color(95,89,85)))
            draw.SimpleText(i==1 and "A" or "D","HK.Struggle",bx,y,Color(12,11,10),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        end
        draw.SimpleText(HS2_TR("ВЫРВАТЬСЯ", "STRUGGLE FREE", "LIVRAR-SE", "LIBERARSE"),"HK.Struggle",x,y+51*s,color_white,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        draw.SimpleText(HS2_TR("ЧЕРЕДУЙ A / D", "ALTERNATE A / D", "ALTERNE A / D", "ALTERNA A / D"),"DermaDefaultBold",x,y+76*s,Color(220,213,200),TEXT_ALIGN_CENTER)
    end
end)
local keys={KEY_1,KEY_2,KEY_3,KEY_4,KEY_A,KEY_D};local previous={}
hook.Add("Think","HalloweenKnife.QTEKeys",function()
    local p=LocalPlayer();if not IsValid(p)then return end
    local qte=HalloweenKnifeExecutionMenuHeld and HalloweenKnifeExecutionMenuHeld(p)
    local victim=p:GetNW2Bool("HK.Victim",false) and p:GetNW2Int("HK.Phase",0)==1
    for i,key in ipairs(keys)do
        local pressed=input.IsKeyDown(key)
        if pressed and not previous[key] and readyInput() and ((qte and i<=4) or (victim and i>4))then
            if victim then p.HKStruggleTap=key;p.HKStruggleTapAt=CurTime()end
            net.Start("HK.QTEInput");net.WriteUInt(p:GetNW2Int("HK.QTEToken",0),16);net.WriteUInt(i,3);net.SendToServer()
        end
        previous[key]=pressed
    end
end)
