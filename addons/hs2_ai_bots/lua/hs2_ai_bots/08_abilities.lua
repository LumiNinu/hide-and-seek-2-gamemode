-- HS2 AI Bots V13 | private module environment
local function kitSlotReady(p,slot)
    return HS2_KitCDLeft and HS2_KitUsesLeft and HS2_KitCDLeft(p,slot)<=0 and HS2_KitUsesLeft(p,slot)~=0
end

function useKit(p,slot,arg)
    if not owned(p) or not abilities:GetBool() or not allowed(p) or not HS2_KitOf or not HS2_KitCDLeft or not HS2_KitUsesLeft or not HS2_KitSetCD then return false end
    if (p.HS2_NoAbilityUntil or 0)>CurTime() or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p)) then return false end
    local kit=HS2_KitOf(p)
    local use=kit and kit.Use and kit.Use[slot]
    if not use or not kit.slots or not kit.slots[slot] or not kitSlotReady(p,slot) then return false end
    local ok,used,cd=pcall(use,p,IsValid(arg) and arg or NULL)
    if not ok then ErrorNoHalt("[HS2 AI] Kit error: "..tostring(used).."\n"); return false end
    if not used then return false end
    if HS2_SendAttackVolume then
        local slotDef=kit.slots[slot]
        local custom=slotDef.hitbox
        if custom==nil and kit.Hitbox then custom=kit.Hitbox end
        local volume
        if isfunction(custom) then volume=custom(p,arg) elseif istable(custom) then volume=custom end
        if custom==nil and HS2_MeleeVolume then volume=HS2_MeleeVolume(p) end
        if volume then HS2_SendAttackVolume(p,volume,1) end
    end
    local n=HS2_KitUsesLeft(p,slot)
    if n>0 then p:SetNWInt("HS2_KitLeft"..slot,n-1) end
    if isnumber(cd) then HS2_KitSetCD(p,slot,cd) end
    return true
end
-- V6: use the real pack entry points (including HS2's input wrappers).
-- KEY_* (physical button) and IN_* (user command mask) are NOT interchangeable.
killerForms = {
    Pumpkin_Rabbit="pill_pumpkinrabbitmod", Nosey="pill_gentoi_nosey",
    Bendy_RedRawn="PIll_redrawnBendy_ah", The_Locust="PIll_locust_ah",
    The_Witch_Sheep="PIll_rachel_ah", The_Withered_Bon="PIll_bon_ds_withered",
    The_Aka_Manto="pill_pakamanto", Ao_Oni="pill_onimod", Sonic_EXE="pill_exemod",
    Sonic_EYX="pill_EYXmod", Ignited_Bonnie="pill_gentoi_ignitedbonnie",
    Herobrine="rpp_herobrine", Indoraptor="pill_indo", killer_default="pill_bonmod"
}
buttonHooks = {
    Nosey="DetectUseKey_Nosey", Bendy_RedRawn="ActivateKeybind_redrawn_gentoi_pills_noodles",
    The_Locust="DetectUseKey_locst", The_Withered_Bon="ActivateKeybind_noodles_bon_withered",
    Ignited_Bonnie="ActivateKeybind_ignited_gentoi_pills", Herobrine="ActivateKeybind_HERObrine_pills_noodles"
}
function skillReady(p,s,name,now,slot)
    if not owned(p) or not abilities:GetBool() or not allowed(p) or (p.HS2_NoAbilityUntil or 0)>now
        or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p)) then return false end
    if s.skillRetry and (s.skillRetry[name] or 0)>now then return false end
    if slot and HS2_KillerCdLeft and (HS2_KillerCdLeft(p,slot) or 0)>0 then return false end
    return true
end
function markSkill(s,name,now,delay,ok,detail)
    s.skillRetry=s.skillRetry or {}
    s.skillRetry[name]=now+(ok and delay or 3)
    s.lastSkill=name; s.lastSkillAt=now; s.lastSkillStatus=detail or (ok and "input dispatched" or "rejected")
    return ok
end
function skillCall(s,name,now,delay,fn,...)
    local ok,ret=pcall(fn,...)
    if not ok then
        ErrorNoHalt("[HS2 AI] "..name..": "..tostring(ret).."\n")
        markSkill(s,name,now,delay,false,"handler error")
        s.skillRetry[name]=now+15
        return false
    end
    return markSkill(s,name,now,delay,ret~=false)
end
function pillInput(p,s,pill,id,name,event,key,now,delay,slot)
    if not skillReady(p,s,name,now,slot) or not IsValid(pill) or not pill.formTable
        or pill:GetPillForm()~=killerForms[id] or pill.animFreeze or pill.plyFrozen or pill.locked
        or (pill.GetChargeTime and pill:GetChargeTime()~=0) then return false end
    local handler
    if event=="KeyPress" then
        if key==IN_ATTACK2 and (not pill.formTable.attack2 or pill.formTable.attack2.mode~="trigger") then return false end
        if key==IN_RELOAD and not isfunction(pill.formTable.reload) then return false end
        handler="pk_pill_keypress"
    else
        handler=buttonHooks[id] or "pk_pill_keypressed"
        -- Thermal vision uses a special wrapper which maps the configured slot 3 to KEY_N.
        if id=="Indoraptor" and key==KEY_3 then handler="Indoraptor_PillHotkeys" end
    end
    -- The Withered pack defines the same form callback as normal Bon, but
    -- its separate hook is not registered in this revision of the pack.
    -- Call exactly this form's callback, through the HS2 input wrapper,
    -- rather than dispatching a normal Bon hook that filters out this form.
    if id=="The_Withered_Bon" and event=="PlayerButtonDown" then
        local native=pill.formTable.ActivateKeybind_noodles_bon
        if not isfunction(native) then return markSkill(s,name,now,delay,false,"missing Withered callback") end
        local function invoke()
            local call=function() return native(p,pill,key) end
            if HS2_RunPillInput then return HS2_RunPillInput(p,pill,key,call,event) end
            return call()
        end
        return skillCall(s,name,now,delay,invoke)
    end
    local fn=(hook.GetTable()[event] or {})[handler]
    if not isfunction(fn) then return markSkill(s,name,now,delay,false,"missing "..handler) end
    -- Pass the configured physical key to the same wrapper that handles real players.
    if event=="PlayerButtonDown" and HS2_KeyFor then
        local bind=({[KEY_1]="hs2_key_pill_1",[KEY_2]="hs2_key_pill_2",[KEY_3]="hs2_key_pill_3",[KEY_R]="hs2_key_pill_r",[KEY_V]="hs2_key_pill_pickup"})[key]
        if bind then local configured=HS2_KeyFor(p,bind); if configured and configured>0 then key=configured end end
    end
    return skillCall(s,name,now,delay,fn,p,key)
end
function skillAim(p,s,enemy,now)
    if not playing(enemy,TEAM_HS_SURVIVOR) or not sight(p,enemy) then return false end
    local ang=(enemy:WorldSpaceCenter()-p:EyePos()):Angle()
    p:SetEyeAngles(Angle(math.Clamp(ang.p,-80,80),ang.y,0))
    s.aimTarget=enemy; s.aimMode=nil; s.aimUntil=now+0.5
    return true
end
function separatedFrom(list,pos,radius)
    if not istable(list) then return false end
    for _,v in pairs(list) do
        local point=isvector(v) and v or (IsValid(v) and v:GetPos() or nil)
        if point and point:DistToSqr(pos)<radius*radius then return false end
    end
    return true
end
function clearCharge(p,e)
    local pos,dest=p:GetPos(),e:GetPos()
    if math.abs(dest.z-pos.z)>=45 or blocked(passage(p,pos,dest,false,e)) then return false end
    local delta=dest-pos
    local n=math.Clamp(math.ceil(delta:Length2D()/100),1,9)
    for i=1,n do
        local point=pos+delta*(i/n)
        local tr=util.TraceLine({start=point+Vector(0,0,24),endpos=point-Vector(0,0,50),mask=MASK_PLAYERSOLID,filter=filter(p,e)})
        if not tr.Hit or tr.StartSolid or tr.HitNormal.z<0.6 then return false end
    end
    return true
end
local function myersWeapon(p)
    local weapon=p:GetActiveWeapon()
    if IsValid(weapon) and weapon:GetClass()=="weapon_halloween_knife" and weapon.GetMeleeReach then return weapon end
end

function meleeReach(p,v)
    local mins,maxs=v:OBBMins(),v:OBBMaxs()
    local radius=math.max(math.abs(mins.x),math.abs(mins.y),maxs.x,maxs.y)
    if p:GetNWString("HS2_CharID","")=="Michael_Myers" then
        local weapon=myersWeapon(p)
        return weapon and weapon:GetMeleeReach()+radius or 0
    end
    local volume=HS2_MeleeVolume and HS2_MeleeVolume(p)
    return (volume and volume.maxs.x or cvnum("hs2_pill_melee_range",95))+radius
end

function meleeHeightOK(p,v,observed)
    local mins,maxs=v:OBBMins(),v:OBBMaxs()
    if p:GetNWString("HS2_CharID","")=="Michael_Myers" then
        local weapon=myersWeapon(p)
        if not weapon then return false end
        local height=p:GetShootPos().z
        local reach=weapon:GetMeleeReach()
        return observed.z+maxs.z>=height-reach and observed.z+mins.z<=height+reach
    end
    local volume=HS2_MeleeVolume and HS2_MeleeVolume(p)
    if not volume then return math.abs(observed.z-p:GetPos().z)<100 end
    return observed.z+maxs.z>=volume.origin.z+volume.mins.z and observed.z+mins.z<=volume.origin.z+volume.maxs.z
end

function meleeReady(p,v)
    if not sight(p,v) then return false end
    if p:GetNWString("HS2_CharID","")=="Michael_Myers" then
        local weapon=myersWeapon(p)
        if not weapon or (HalloweenKnifeCanHarm and not HalloweenKnifeCanHarm(v,p)) then return false end
        local reach,start,dir=weapon:GetMeleeReach(),p:GetShootPos(),p:GetAimVector()
        local direct=util.TraceLine({start=start,endpos=start+dir*reach,filter=p,mask=MASK_SHOT})
        if direct.Hit then return direct.Entity==v and not direct.StartSolid end
        local trace=HalloweenKnifeTargetTrace and HalloweenKnifeTargetTrace(p,reach,dir,v)
        return trace and trace.Entity==v or false
    end
    if HS2_MeleeTargets then
        for _,target in ipairs(HS2_MeleeTargets(p)) do if target==v then return true end end
        return false
    end
    return p:GetPos():DistToSqr(v:GetPos())<meleeReach(p,v)^2
end
local specialSkills=CreateConVar("hs2_ai_special_abilities","1",FCVAR_ARCHIVE,"Allow bot portal travel and native special movement",0,1)
local function travelTarget(p,s,now)
    -- Only current perception or the last legitimately observed position.
    if playing(s.enemy,TEAM_HS_SURVIVOR) and (s.perception=="LOS" or auraReason(p,s.enemy,now)) then
        return s.enemy:GetPos()
    end
    if (s.seenUntil or 0)>now then return s.lastSeen end
end
local function chooseTravel(p,s,pill,id,now)
    if not specialSkills:GetBool() or not p:OnGround() or s.doorPlan or s.hop or s.drop or s.unstuck or nearNarrowPortal(p,s) then return false end
    local target=travelTarget(p,s,now)
    if not target then return false end
    local pos=p:GetPos(); local distance=pos:Distance(target)
    if distance<750 then return false end
    local locust=id=="The_Locust"
    local list=locust and pill.locust_tvtable or pill.InkTable_portal
    local probe=locust and HS2_LocustBotExitPoint or HS2_BendyBotExitPoint
    local travel=locust and HS2_LocustBotTravel or HS2_BendyBotTravel
    local name=locust and "Locust travel" or "Bendy travel"
    if not isfunction(probe) or not isfunction(travel) or not istable(list)
        or not skillReady(p,s,name,now,locust and 2 or nil) then return false end
    if not locust then
        local nearby=false
        for _,v in ipairs(list) do if IsValid(v) and v:GetPos():DistToSqr(pill:GetPos())<160^2 then nearby=true; break end end
        if not nearby then return false end
    end
    local best,score
    for _,v in ipairs(list) do
        if IsValid(v) and v:GetPos():DistToSqr(pos)>400^2 and v:GetPos():Distance(target)<distance-350 then
            local q,ang,exit=probe(p,v)
            if q then
                local point=exit or q+ang:Forward()*50
                local remaining=point:Distance(target)
                if math.abs(point.z-target.z)<160 and remaining>100 and remaining<distance-350
                    and (not score or remaining<score) then best=v; score=remaining end
            end
        end
    end
    if not best then return false end
    if skillCall(s,name,now,8,travel,p,best) then
        s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.way=nil; s.steer=nil
        s.portalSteer=nil; s.localPathPatch=nil; s.stop=true; s.attack=false; s.sprint=false
        return true
    end
    return false
end

-- Special modes are intentionally separate from ground NAV and the normal
-- allowed() gate. Only a short supported, collision-checked approach is used.
local function abilityRoom(p,q)
    if not util.IsInWorld(q) then return false end
    local mn,mx=p:GetHull()
    local at=q+Vector(0,0,2)
    if not util.IsInWorld(at+Vector(0,0,mx.z)) then return false end
    local f=filter(p)
    local tr=util.TraceHull({start=at,endpos=at,mins=mn,maxs=mx,filter=f,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})
    if blocked(tr) then return false end
    local floor=util.TraceLine({start=at+Vector(0,0,8),endpos=at-Vector(0,0,26),filter=f,mask=MASK_PLAYERSOLID})
    return floor.Hit and not floor.StartSolid and floor.HitNormal.z>=0.65
end
local function modeSegment(p,a,b)
    local mn,mx=p:GetHull()
    local lift=Vector(0,0,2)
    if blocked(util.TraceHull({start=a+lift,endpos=b+lift,mins=mn,maxs=mx,filter=filter(p),
        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT})) then return false end
    local n=math.Clamp(math.ceil((b-a):Length2D()/80),1,9)
    for i=1,n do
        if not abilityRoom(p,a+(b-a)*(i/n)) then return false end
    end
    return true
end
local function modeGoal(p,enemy,standOff)
    if not p:OnGround() or not sight(p,enemy) then return end
    local pos=p:GetPos(); local delta=enemy:GetPos()-pos
    if math.abs(delta.z)>18 then return end
    delta.z=0
    local d=delta:Length2D()
    if d<standOff+180 then return end
    local q=pos+delta:GetNormalized()*math.min(520,d-standOff)
    if modeSegment(p,pos,q) then return q end
end
local function beginAbilityMove(p,s,kind,q,now,slot)
    s.abilityMove={kind=kind,goal=q,origin=p:GetPos(),safe=p:GetPos(),round=HS2.RoundStartTime,
        started=now,untilTime=now+5,slot=slot,move=false}
    s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.way=nil; s.steer=nil; s.hop=nil; s.drop=nil
    s.portalSteer=nil; s.localPathPatch=nil; s.stop=true; s.attack=false; s.sprint=false
    s.lastSkillStatus="special movement"
end
local function realitySlot(p,now)
    local H=HalloweenKnifeHunt
    if not H or not H.Loadout or not H.UseAbility or p:GetNW2Float("HK.CD.reality",0)>now then return end
    for i=1,3 do
        local def=H.Loadout(p,i)
        if def and def.id=="reality" then return i end
    end
end
local function specialActive(p,m)
    if m.kind=="shape" then return p:GetNW2Bool("HK.Shape",false) end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    return IsValid(pill) and pill:GetNWBool("HerobrineCloaked",false)
end
function abilityMoveTick(p,s,now)
    local m=s and s.abilityMove
    if not m then return false end
    if not p:Alive() or m.round~=HS2.RoundStartTime or not specialActive(p,m) then
        s.abilityMove=nil; s.path=nil; s.pathIndex=nil; s.way=nil; s.steer=nil
        s.stuckPos=nil; s.stuckAt=nil; s.nextThink=0; s.pathRetryAt=0
        s.lastSkillStatus="normal movement restored"
        return false
    end
    if now<(m.checkAt or 0) then return true end
    m.checkAt=now+0.12
    local pos=p:GetPos()
    local safe=abilityRoom(p,pos)
    if safe then m.safe=pos end
    local interrupted=not enabled:GetBool() or not abilities:GetBool() or not specialSkills:GetBool() or not active() or p:IsFrozen()
        or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p))
    local delta=m.goal-pos; delta.z=0
    local distance=delta:Length2D()
    local passed=(pos-m.goal):Dot(m.goal-m.origin)>0
    if distance<=26 or passed or now>=m.untilTime or interrupted then m.exit=true end
    if m.kind=="shape" and p:GetNW2Int("HK.ShapePhase",0)~=2 then
        m.move=false; return true
    end
    if m.exit and safe then
        m.move=false
        if now>=(m.exitAt or 0) then
            m.exitAt=now+0.35
            if m.kind=="shape" then
                local H=HalloweenKnifeHunt
                local slot=not interrupted and realitySlot(p,now)
                if slot and H and H.UseAbility then skillCall(s,"Myers reality exit",now,5,H.UseAbility,p,slot)
                elseif HalloweenKnifeToggleShape then skillCall(s,"Myers shape exit",now,2,HalloweenKnifeToggleShape,p) end
                -- If normal exit is refused near a witness, retreat along the
                -- checked approach instead of staying in an endless flight.
                if p:GetNW2Bool("HK.Shape",false) and p:GetNW2Int("HK.ShapePhase",0)==2
                    and now-m.started>6 and (pos-m.origin):Length2D()>28 then
                    m.goal=m.origin; m.exit=false; m.untilTime=now+2
                end
            else
                local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
                local fn=IsValid(pill) and pill.formTable and pill.formTable.herobrine_survivor_keybinds
                if isfunction(fn) and now>=(pill.durcdHerobrine_r or 0) then
                    -- This is the native cloak-off path, not skillReady(),
                    -- because the pack itself switched MOVETYPE_NOCLIP.
                    local ok,err=pcall(fn,p,pill,KEY_R)
                    if not ok then ErrorNoHalt("[HS2 AI] Herobrine cloak exit: "..tostring(err).."\n") end
                end
            end
        end
        return true
    end
    if m.exit and not safe then
        m.goal=m.safe
        delta=m.goal-pos; delta.z=0; distance=delta:Length2D()
    end
    if distance<=8 or interrupted then m.move=false; return true end
    local check=pos+delta:GetNormalized()*math.min(distance,100)
    if modeSegment(p,pos,check) then
        m.move=true
    else
        m.move=false; m.exit=true
    end
    return true
end
function abilityMoveInput(p,s,cmd,now)
    local m=s and s.abilityMove
    if not m or not specialActive(p,m) then return false end
    if not m.move or not enabled:GetBool() or not abilities:GetBool() or not specialSkills:GetBool() or not active() or p:IsFrozen()
        or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p)) then return true end
    if m.kind=="shape" and p:GetNW2Int("HK.ShapePhase",0)~=2 then return true end
    local delta=m.goal-p:GetPos(); delta.z=0
    local d=delta:Length2D()
    if d<18 then return true end
    local ang=Angle(0,delta:Angle().y,0)
    cmd:SetViewAngles(ang); p:SetEyeAngles(ang)
    if m.kind=="cloak" and now>=(m.commandTraceAt or 0) then
        -- NOCLIP itself does not collide. Predict a braking margin using
        -- actual current velocity; no attempt to fly through solid objects.
        m.commandTraceAt=now+0.06
        local pos=p:GetPos()
        local v=p:GetVelocity(); v.z=0
        local ahead=pos+delta:GetNormalized()*math.min(d,math.max(70,v:Length2D()*0.22+30))
        m.commandClear=modeSegment(p,pos,ahead)
        if not m.commandClear then m.move=false; m.exit=true end
    end
    if m.kind=="cloak" and m.commandClear==false then return true end
    -- Native FLY/NOCLIP owns actual speed. Limit requested movement near exit.
    cmd:SetForwardMove(math.min(m.kind=="shape" and 210 or 65,math.max(10,d*0.40)))
    cmd:AddKey(IN_FORWARD)
    return true
end

-- A deployable solid must leave a route around its predicted footprint.
-- Bendy's native animation event creates the prop 60 units in front of
-- the puppet. Do not change the native ability or spawn/remove props here.
local function safeCutoutPlacement(p,s,pill)
    if s.doorPlan or nearNarrowPortal(p,s) or s.hop or s.drop or s.unstuck
        or (s.stairUntil or 0)>CurTime() then return false end
    local puppet=pill:GetPuppet()
    if not IsValid(puppet) or not p:OnGround() then return false end
    local area=s.currentArea
    if not navValid(area) or navAttr(area,NAV_MESH_STAIRS or 4096)
        or math.min(area:GetSizeX(),area:GetSizeY())<120 then return false end
    local pos=p:GetPos()
    local forward=puppet:GetForward(); forward.z=0
    if forward:Length2D()<0.5 then return false end
    forward:Normalize()
    local at=puppet:GetPos()+puppet:GetForward()*60
    if (at-pos):Length2D()>100 then return false end
    local mn,mx=hullFor(p,false)
    local half=math.max(math.abs(mn.x),math.abs(mx.x),math.abs(mn.y),math.abs(mx.y))
    -- Render bounds are conservative; if the model is missing use a safe
    -- margin. No assumed collision-free doorway based solely on NAV width.
    local cardHalf=36
    if util.GetModelBounds then
        local lo,hi=util.GetModelBounds("models/Gentoi/anologhorror/Cardboard_redrawn.mdl")
        if isvector(lo) and isvector(hi) then
            cardHalf=math.max(cardHalf,math.abs(lo.x),math.abs(lo.y),math.abs(hi.x),math.abs(hi.y))
        end
    end
    local side=Vector(-forward.y,forward.x,0)
    local width=cardHalf+half+16
    if width>120 then return false end
    local f=filter(p)
    local floor=groundPoint(p,at)
    if not floor or math.abs(floor.z-pos.z)>p:GetStepSize() then return false end
    -- Reject nearby door leaves/frames and cramped rooms. Check both legs
    -- of each bypass with the real standing hull and supported floor.
    for _,sign in ipairs({-1,1}) do
        local near=groundPoint(p,pos+side*width*sign)
        local far=groundPoint(p,floor+side*width*sign+forward*(cardHalf+half+16))
        if not near or not far or not doorSegment(p,pos,near,false)
            or not doorSegment(p,near,far,false) then return false end
    end
    -- The placement itself must have clearance; do not spawn in a door,
    -- wall, another prop or another player.
    local lift=Vector(0,0,3)
    local tr=util.TraceHull({start=floor+lift,endpos=floor+lift,
        mins=Vector(-cardHalf,-cardHalf,0),maxs=Vector(cardHalf,cardHalf,math.max(64,mx.z)),
        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    return not blocked(tr)
end

function killerSkills(p,s,enemy,d,now)
    local id=p:GetNWString("HS2_CharID","")
    local visible=d and playing(enemy,TEAM_HS_SURVIVOR) and sight(p,enemy)
    if not visible then enemy=nil; d=nil end
    local pos=p:GetPos()
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    local quiet=not d and (s.seenUntil or 0)<=now
        and not s.doorPlan and not s.hop and not s.drop and not s.unstuck and not nearNarrowPortal(p,s)
    local frac=staminaFraction(p)
    local function input(name,key,delay,slot,event)
        return pillInput(p,s,pill,id,name,event or "PlayerButtonDown",key,now,delay,slot)
    end
    local function secondary(name,delay,slot)
        return input(name,IN_ATTACK2,delay,slot,"KeyPress")
    end
    -- A hook returning nil only proves that it was invoked. For abilities
    -- with synchronous pack state, confirm that the actual state changed.
    local function confirmed(name,key,delay,slot,event,read)
        local before=read()
        if not input(name,key,delay,slot,event) then return false end
        local changed=read()~=before
        return markSkill(s,name,now,delay,changed,changed and "native effect confirmed" or "pack did not activate")
    end
    local function aim() return skillAim(p,s,enemy,now) end
    local function can(name,slot) return skillReady(p,s,name,now,slot) end
    local function chase(lo,hi) return d and d>=lo and d<=hi end
    local function placed(name,delay,key,slot,event)
        if input(name,key,delay,slot,event) then s.pauseUntil=now+0.8; return true end
    end
    if id=="Michael_Myers" then
        -- This class uses a SWEP rather than a pill. Never open client-only menus.
        local H=HalloweenKnifeHunt
        if not H or not H.Weapon or not H.Weapon(p) then return end
        if p:GetNW2Bool("HK.Shape",false) or IsValid(p:GetNW2Entity("HK.ActionWeapon")) then return end
        if H.ToggleSense and H.StalkTier then
            local sensing=p:GetNW2Bool("HK.Sense",false)
            if sensing then
                if not d or d<230 or H.StalkTier(p,enemy)>=2 or now>=(s.myersSenseUntil or 0) then
                    skillCall(s,"Myers end stalk",now,1,H.ToggleSense,p)
                elseif aim() then s.sprint=false; s.attack=false; return end
            elseif chase(320,850) and H.StalkTier(p,enemy)<1 and can("Myers stalk") and aim()
                and not s.doorPlan and not nearNarrowPortal(p,s) then
                if skillCall(s,"Myers stalk",now,12,H.ToggleSense,p) then
                    s.myersSenseUntil=now+4; s.sprint=false; s.attack=false; return
                end
            end
        end
        local rs=realitySlot(p,now)
        if specialSkills:GetBool() and rs and chase(540,1150) and frac>0.4 and not p:GetNW2Bool("HK.Sense",false)
            and not s.doorPlan and not nearNarrowPortal(p,s) and can("Myers shape")
            and HalloweenKnifeShapeReady and HalloweenKnifeToggleShape and HalloweenKnifeShapeReady(p,false) then
            local q=modeGoal(p,enemy,250)
            if q and skillCall(s,"Myers shape",now,15,HalloweenKnifeToggleShape,p,false) then
                if p:GetNW2Bool("HK.Shape",false) then beginAbilityMove(p,s,"shape",q,now,rs); return end
            end
        end
        if H.Loadout and H.UseAbility then
            for slot=1,3 do
                local def=H.Loadout(p,slot)
                if def and ((def.id=="blackout" and chase(120,600)))
                    and p:GetNW2Float("HK.CD."..def.id,0)<=now and can("Myers "..def.id) then
                    if skillCall(s,"Myers "..def.id,now,5,H.UseAbility,p,slot) then return end
                end
            end
        end
        local weapon=myersWeapon(p)
        if not weapon or not m1Available(p,now) then return end
        local grabReach=weapon.GrabReach
        if grabReach and chase(25,grabReach+16) and can("Myers grab") and isfunction(HalloweenKnifeTryGrab)
            and HalloweenKnifeTargetTrace and (weapon.HKNextGrab or 0)<=now
            and (not H.StalkTier or H.StalkTier(p,enemy)>=1) and aim() then
            local trace=HalloweenKnifeTargetTrace(p,grabReach,p:GetAimVector(),enemy,weapon.GrabAngle,true)
            if trace and trace.Entity==enemy and skillCall(s,"Myers grab",now,12,HalloweenKnifeTryGrab,p) then return end
        end
        if d and d<=meleeReach(p,enemy) and can("Myers heavy") and aim() and meleeReady(p,enemy) then
            -- Heavy attack via the ordinary SWEP input; no simulated QTE result.
            s.secondaryUntil=now+0.18; s.attackUntil=0
            markSkill(s,"Myers heavy",now,4,true,"command queued")
        end
        return
    end
    if id=="killer_default" then return end
    if not IsValid(pill) or not pill.formTable or pill:GetPillForm()~=killerForms[id] or pill.animFreeze or pill.plyFrozen or pill.locked then return end
    if (id=="The_Locust" or id=="Bendy_RedRawn") and chooseTravel(p,s,pill,id,now) then return end
    if id=="Nosey" or id=="Pumpkin_Rabbit" or id=="The_Witch_Sheep" or id=="Indoraptor" then return
    elseif id=="Ignited_Bonnie" then
        if pill:GetNWFloat("BonnieRushdown_Gentoi_Duration",0)>now or pill:GetNWBool("BonnieRushdown_Gentoi_toggle",false) then return end
        if (not HS2_BonnieRushTime or HS2_BonnieRushTime()>0)
            and chase(200,850) and frac>0.25 and can("Bonnie rush",1) and clearCharge(p,enemy) and aim() then
            confirmed("Bonnie rush",KEY_R,5,1,"PlayerButtonDown",function() return pill:GetNWFloat("BonnieRushdown_Gentoi_Duration",0) end)
        end
    elseif id=="Sonic_EXE" then
        if chase(170,680) and frac>0.25 and clearCharge(p,enemy) and can("EXE dash",1) and aim() then
            confirmed("EXE dash",IN_ATTACK2,5,1,"KeyPress",function() return pill:GetNWInt("exeDashCD",0) end)
        elseif quiet and p:OnGround() and p:GetVelocity():Length2D()<180 and (not pill.trapPoint or #pill.trapPoint<6)
            and (not pill.trapPoint or separatedFrom(pill.trapPoint,pos,380)) and can("EXE trap") then
            placed("EXE trap",22,IN_RELOAD,nil,"KeyPress")
        end
    elseif id=="The_Aka_Manto" then
        -- Silent mode forbids M1. Leave it before reaching melee range:
        -- the pack itself enforces a two-second attack lock after early exit.
        if p._isSilent and d and not p._postKillCooldown
            and d<=meleeReach(p,enemy)+180 and math.abs(enemy:GetPos().z-pos.z)<80
            and p:GetNWFloat("AkaManto_SilentEnd",0)>now+2.2
            and can("Aka end silence") then
            confirmed("Aka end silence",IN_ATTACK2,4,nil,"KeyPress",function() return p._isSilent==true end)
        end
        return
    elseif id=="Sonic_EYX" then
        if p.isInvisible then
            if (chase(0,95) and aim()) or (now-(s.eyxInvisibleAt or now)>10 and quiet) then
                if p.InvisEYX then secondary("EYX reveal",4) end
            end
        elseif not p.isOnCooldown and chase(180,700) and frac>0.25 and can("EYX leap",2) and jumpAllowed(p,now)
            and p:OnGround() and clearCharge(p,enemy) and aim() then
            s.leapUntil=now+0.25; s.leapIssued=false
            markSkill(s,"EYX leap",now,8,true,"jump queued")
        elseif not p.isOnCooldown and (quiet or chase(300,1000)) and can("EYX ghost",1) then
            if confirmed("EYX ghost",IN_ATTACK2,8,1,"KeyPress",function() return p.isInvisible==true end) then s.eyxInvisibleAt=now end
        end
        if p.isInvisible and not s.eyxInvisibleAt then s.eyxInvisibleAt=now end
    elseif id=="Ao_Oni" then
        -- HS2's normal R opens a picker. Use the same validated transformation function
        -- with a visible living survivor, never generate a fake network message.
        local disguised=pill:GetNWBool("OniShapeshifted",false)
        if disguised then
            -- Approach like a survivor while the native exit is recharging;
            -- do not reveal the disguise with constant sprint/attack inputs.
            s.attack=false
            if d and d<650 then s.sprint=false end
            local range=cvnum("hs2_oni_exit_radius",150)
            if chase(0,range) and can("Oni transform",2) and aim() then
                confirmed("Oni transform",IN_RELOAD,5,2,"KeyPress",function() return pill:GetNWBool("OniShapeshifted",false) end)
            end
        elseif not disguised then
            local mimic=oniHiddenTarget(p,s,enemy,now)
            if IsValid(mimic) and p:OnGround() and not p.OnHold
                and pill:GetNWInt("ShapeshiftCooldown",0)+15<=now and isfunction(Shapeshift)
                and HS2_PillVictimOK and HS2_PillVictimOK(mimic,p) and can("Oni transform",2) then
                skillCall(s,"Oni transform",now,6,Shapeshift,p,pill,true,mimic)
                s.oniHiddenSince=nil
            end
        end
    elseif id=="The_Locust" then
        if quiet and p:OnGround() and not pill:GetNWBool("locust_indomain_gen",false)
            and istable(pill.locust_tvtable) and #pill.locust_tvtable<7
            and not nearNarrowPortal(p,s) and not s.doorPlan and not s.hop and not s.drop
            and separatedFrom(pill.locust_tvtable,pos,420) and can("Locust TV",1) then
            -- A TV scans the surrounding 350 units. Prefer junctions or
            -- larger areas rather than filling a tight door or dead end.
            local a=s.currentArea
            if navValid(a) and (#navInfo(a).adj>=3 or (a:GetSizeX()>=150 and a:GetSizeY()>=150))
                and confirmed("Locust TV",KEY_1,15,1,"PlayerButtonDown",function() return #pill.locust_tvtable end) then
                s.pauseUntil=now+0.8
            end
        end
    elseif id=="Bendy_RedRawn" then
        if p:GetNWInt("DisablePlayerMovement_gentoi_redrawn_stun",0)>now
            or pill:GetNWInt("redrawn_abilityprvention",0)>now
            or pill:GetNWInt("DisablePlayerMovement_gentoi_redrawn_stun",0)>now
            or pill:GetNWBool("EnterPortal_redrawn",false) then return end
        local range=cvnum("hs2_bendy_pull_range",240)
        if d and d>meleeReach(p,enemy) and d<=range+96 and HS2_BendyGraspTargets
            and can("Bendy grasp",3) and pill:GetNWInt("Ability3_cooldown",0)<=now and aim() then
            local puppet=pill:GetPuppet()
            local bone=IsValid(puppet) and puppet:LookupBone("Hand.R")
            local matrix=bone and puppet:GetBoneMatrix(bone)
            if matrix then
                for _,target in ipairs(HS2_BendyGraspTargets(p,pill,matrix:GetTranslation(),range)) do
                    if target==enemy then
                        confirmed("Bendy grasp",KEY_3,4,3,"PlayerButtonDown",function() return pill:GetNWInt("Ability3_cooldown",0) end)
                        break
                    end
                end
            end
        elseif quiet and p:OnGround() and pill:GetNWInt("Ability2_cooldown",0)<=now
            and istable(pill.InkTable_cardboard) and separatedFrom(pill.InkTable_cardboard,pos,260)
            and can("Bendy cutout") and (not HS2_BendyCanPlace or HS2_BendyCanPlace(pill))
            and safeCutoutPlacement(p,s,pill) then
            if confirmed("Bendy cutout",KEY_2,14,nil,"PlayerButtonDown",function() return pill:GetNWInt("Ability2_cooldown",0) end) then
                -- The actual cutout is deployed by the animation event;
                -- its cooldown confirms that placement started, not spawned.
                s.pauseUntil=now+0.8
            end
        elseif quiet and p:OnGround() and pill:GetNWInt("Ability1_cooldown",0)<=now
            and istable(pill.InkTable_portal) and #pill.InkTable_portal<10 and can("Bendy portal") then
            local eye=p:EyePos()
            for _,off in ipairs({0,90,-90,180}) do
                local ang=Angle(0,p:EyeAngles().y+off,0)
                local tr=util.TraceLine({start=eye,endpos=eye+ang:Forward()*150,mask=MASK_SOLID,filter=filter(p)})
                if tr.HitWorld and not tr.StartSolid and math.abs(tr.HitNormal.z)<0.5
                    and separatedFrom(pill.InkTable_portal,tr.HitPos,330) then
                    p:SetEyeAngles(ang)
                    if confirmed("Bendy portal",KEY_1,18,nil,"PlayerButtonDown",function() return pill:GetNWInt("PortalCount",0) end) then
                        s.pauseUntil=now+0.8
                    end
                    break
                end
            end
        end
    elseif id=="The_Withered_Bon" then
        if not IsValid(pill.Ragdollentity) and pill:GetNW2Bool("HoldingDownMenu_space_bon",false)
            and now-(s.witheredCarryAt or now)>1.5 then
            confirmed("Withered cancel shield",KEY_V,5,nil,"PlayerButtonDown",function() return pill:GetNW2Bool("HoldingDownMenu_space_bon",false) end)
            return
        end
        if not IsValid(pill.Ragdollentity) and not pill:GetNWBool("FakePuppet_witheredbon_gentoi",false) then
            if quiet and not pill:GetNW2Bool("HoldingDownMenu_space_bon",false) and can("Withered shield",2) then
                for _,rag in ipairs(ents.FindInSphere(pos,100)) do
                    if IsValid(rag) and rag:GetClass()=="prop_ragdoll" then
                        local tr=util.TraceLine({start=p:EyePos(),endpos=rag:WorldSpaceCenter(),mask=MASK_SOLID,filter=filter(p)})
                        if not tr.Hit or tr.Entity==rag then
                            if confirmed("Withered shield",KEY_V,6,2,"PlayerButtonDown",function() return pill:GetNW2Bool("HoldingDownMenu_space_bon",false) end) then
                                s.witheredCarryAt=now
                            end
                            return
                        end
                    end
                end
            end
            -- True form returns to its original body on contact/timeout.
            -- Activate it to scout or mark a reachable target, not while
            -- fighting in melee or at an obstructed doorway.
            if not pill:GetNW2Bool("HoldingDownMenu_space_bon",false) and p:OnGround()
                and not s.doorPlan and not nearNarrowPortal(p,s) and not s.hop and not s.drop
                and can("Withered true form",1)
                and (chase(220,650) and clearCharge(p,enemy) or quiet and cover(p,pos)>=2) then
                confirmed("Withered true form",KEY_1,8,1,"PlayerButtonDown",function() return pill:GetNWBool("FakePuppet_witheredbon_gentoi",false) end)
            end
        elseif IsValid(pill.Ragdollentity) and chase(0,150) then
            -- Drop shield before normal M1; the pack owns the drop cooldown.
            input("Withered drop",KEY_V,5)
        end
    elseif id=="Herobrine" then
        if specialSkills:GetBool() and chase(480,1100) and frac>0.35 and not s.doorPlan and not nearNarrowPortal(p,s)
            and not pill:GetNWBool("HerobrineCloaked",false) and (pill._rpp_inviscd or 0)<=now
            and (pill.durcdHerobrine_r or 0)<=now and (p._rpp_standstilldur or 0)<=now
            and (not pill.GetCloakLeft or pill:GetCloakLeft()>10) and can("Herobrine cloak") then
            local q=modeGoal(p,enemy,250)
            if q and confirmed("Herobrine cloak",KEY_R,8,nil,"PlayerButtonDown",function() return pill:GetNWBool("HerobrineCloaked",false) end) then
                beginAbilityMove(p,s,"cloak",q,now)
            end
        end
        return
    end
end
-- Guard's taser and flashlight both use the puppet's upper torso in HS2.
function abilityAimPoint(enemy,mode)
    local target=body(enemy)
    if mode=="guard" then
        local puppet=target~=enemy and target.GetPuppet and target:GetPuppet()
        if IsValid(puppet) then
            local mins,maxs=puppet:WorldSpaceAABB()
            return Vector((mins.x+maxs.x)*0.5,(mins.y+maxs.y)*0.5,mins.z+(maxs.z-mins.z)*0.72)
        end
        return target:WorldSpaceCenter()+Vector(0,0,10)
    end
    return target:WorldSpaceCenter()
end

local function runnerShoveAim(p,enemy)
    local target=body(enemy)
    local delta=target:GetPos()-p:GetPos()
    if delta:Length2D()>cvnum("hs2_runner_shove_range",110)
        or math.abs(delta.z)>cvnum("hs2_runner_shove_vertical",72) then return false end
    local start=p:EyePos()
    local point=target~=enemy and target:GetPos()+Vector(0,0,40) or enemy:EyePos()
    local aim=Angle(0,p:GetAngles().y,0):Forward()
    if aim:Dot((point-start):GetNormalized())<cvnum("hs2_runner_shove_dot",0.15) then return false end
    return not blocked(util.TraceLine({start=start,endpos=point,mask=MASK_SHOT,filter=filter(p,enemy)}))
end

local function angelThreat(p,enemy)
    local radius=cvnum("hs2_angel_radius",150)
    local spotted=enemy:GetPos()
    local ritual=p:GetNWBool("HS2_AngelRitOn",false)
    local teammate,threatened=false,false
    for _,ally in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
        if ally~=p and playing(ally,TEAM_HS_SURVIVOR) and p:GetPos():DistToSqr(ally:GetPos())<=radius^2 then
            teammate=true
            if not ally.HS2_AngelNoGuard and spotted:DistToSqr(ally:GetPos())<=(meleeReach(enemy,ally)+80)^2 then threatened=true end
        end
    end
    return teammate and (threatened or (ritual and spotted:DistToSqr(p:GetPos())<=(meleeReach(enemy,p)+80)^2))
end

function skillDecision(p,s,enemy,d,now)
    if not abilities:GetBool() or now<(s.skillAt or 0) then return end
    local killer=p:Team()==TEAM_HS_KILLER
    s.skillAt=now+(killer and 0.65 or (IsValid(enemy) and 0.23 or 0.65))+math.Rand(0,0.12)
    if killer then killerSkills(p,s,enemy,d,now); return end
    if IsValid(enemy) and not sight(p,enemy) then
        -- A real WH may guide a turn, but attacks still require clear geometry.
        if auraReason(p,enemy,now) and lineOfSight(p,enemy) then
            p:SetEyeAngles((abilityAimPoint(enemy)-p:EyePos()):Angle())
        else enemy=nil; d=nil end
    end
    local id=p:GetNWString("HS2_CharID","")
    local frac=staminaFraction(p)
    local function aimAt(e,seconds,mode)
        if s.aimTarget~=e or s.aimMode~=mode then s.inputSightAt=0 end
        s.aimTarget=e; s.aimMode=mode; s.aimUntil=now+seconds
        p:SetEyeAngles((abilityAimPoint(e,mode)-p:EyePos()):Angle())
    end
    local function use(name,slot,arg)
        if not useKit(p,slot,arg) then return false end
        s.lastSkill=name; s.lastSkillAt=now; s.lastSkillStatus="activated"
        return true
    end
    local quiet=not d and not heatCombat(p,s,now)
    local targetStunned=IsValid(enemy) and HS2_IsStunned and HS2_IsStunned(enemy)
    if id=="survivor_default" then
        if d and not targetStunned and p:OnGround() and kitSlotReady(p,1)
            and (body(enemy):GetPos()-p:GetPos()):Length2D()<=cvnum("hs2_runner_shove_range",110)+12 then
            -- Body yaw can lag the camera until the next movement command.
            -- Hold real aim briefly and fire only when native geometry passes.
            s.shoveTarget=enemy; s.shoveUntil=now+0.6
            aimAt(enemy,0.6)
            if runnerShoveAim(p,enemy) and use("Runner shove",1) then s.shoveTarget=nil end
        elseif quiet and p:Health()<p:GetMaxHealth()-20 then use("Runner recovery",2)
        elseif d and not targetStunned and d>450 and d<850 and frac>0.35 then use("Runner adrenaline",3) end
    elseif id=="survivor_luck" then
        if p.HS2_LuckAiming then
            if d then aimAt(enemy,math.max(0.1,p:GetNWFloat("HS2_LuckGunUntil",now)-now)) end
        elseif d and not targetStunned and d>100 and (not GetGlobalBool("HS2_LMS",false) or cvnum("hs2_luck_lms",1)~=0) and kitSlotReady(p,2)
            and p:EyePos():DistToSqr(abilityAimPoint(enemy))<=cvnum("hs2_luck_gun_range",1500)^2
            and p:GetNWInt("HS2_LuckCharges",0)>=cvnum("hs2_luck_gun_cost",3)
            and use("Luck pistol",2) then
            aimAt(enemy,cvnum("hs2_luck_gun_delay",1.5)+0.3)
        elseif quiet then use("Luck coin",1) end
    elseif id=="survivor_angel" then
        if d and not targetStunned and not GetGlobalBool("HS2_LMS",false) and (p.HS2_AngelGuard or 0)<=now
            and kitSlotReady(p,1) and angelThreat(p,enemy) then
            use("Angel guard",1)
        elseif quiet then
            -- Place only at a checked, reachable, sheltered position. Never move an existing ritual.
            if not p:GetNWBool("HS2_AngelRitOn",false) and s.ritualGoal and p:OnGround()
                and p:GetPos():DistToSqr(s.ritualGoal)<75*75 and ritualSafe(p,s,p:GetPos(),now) then
                if use("Angel ritual",3) then s.ritualGoal=nil; s.pauseUntil=now+0.9; s.patrol=nil end
            end
            if cover(p,p:GetPos())>=2 and not (s.pauseUntil and s.pauseUntil>now) then
                for _,other in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
                    if other~=p and other.HS2_Dead and not other.HS2_LateJoin then
                        if use("Angel revive",2,other) then s.pauseUntil=now+1.1; break end
                    end
                end
            end
        end
    elseif id=="survivor_trapper" then
        if d and d<400 then use("Trapper mine",2) end
    elseif id=="survivor_nightguard" and d and not targetStunned and not IsValid(p.HS2_NGTetherK) then
        local point=abilityAimPoint(enemy,"guard")
        local distance=p:EyePos():Distance(point)
        local tr=util.TraceLine({start=p:EyePos(),endpos=point,mask=MASK_SOLID_BRUSHONLY})
        if blocked(tr) then return end
        local range=cvnum("hs2_ng_taser_range",700)
        local shield=HS2_BonShieldBlocks and HS2_BonShieldBlocks(enemy,p)
        local taser=distance<=range and not shield and kitSlotReady(p,1) and not GetGlobalBool("HS2_LMS",false)
        if p.HS2_NGAim and taser then
            local stage1=math.max(0.05,cvnum("hs2_ng_taser_s1",0.5))
            local stage2=math.max(stage1+0.1,cvnum("hs2_ng_taser_s2",1.5))
            local held=now-(p.HS2_NGChargeStart or now)
            if held>=stage1 and (held>=stage2 or distance<=range*0.65) then
                aimAt(enemy,0.4,"guard")
                if use("Night Guard taser shot",1) then return end
            else
                aimAt(enemy,0.9,"guard")
                return
            end
        elseif not p.HS2_NGAim and taser and distance>range*0.12 then
            if use("Night Guard taser charge",1) then
                aimAt(enemy,0.9,"guard")
                return
            end
        end
        if distance<=cvnum("hs2_ng_flash_range",600) and kitSlotReady(p,3) then
            aimAt(enemy,0.4,"guard")
            use("Night Guard flashlight",3)
        end
    end
end
-- A short pending shove is evaluated after view input, not on a slow brain tick.
function survivorDefenseInput(p,s,now)
    local v=s.shoveTarget
    if not v then return end
    if now>(s.shoveUntil or 0) or not playing(v,TEAM_HS_KILLER) or not kitSlotReady(p,1)
        or not p:OnGround() or not abilities:GetBool() then s.shoveTarget=nil; return end
    if now<(s.shoveProbeAt or 0) then return end
    s.shoveProbeAt=now+0.07
    if lineOfSight(p,v) and runnerShoveAim(p,v) and useKit(p,1) then
        s.shoveTarget=nil; s.lastSkill="Runner shove"; s.lastSkillAt=now; s.lastSkillStatus="native shove"
    end
end
-- Local steering uses real player hulls. Never force movement into a blocked corridor.
