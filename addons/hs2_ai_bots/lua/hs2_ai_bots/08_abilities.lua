-- HS2 AI Bots V13 | private module environment
function useKit(p,slot,arg)
    if not owned(p) or not abilities:GetBool() or not allowed(p) or not HS2_KitOf or not HS2_KitCDLeft or not HS2_KitUsesLeft or not HS2_KitSetCD then return false end
    if (p.HS2_NoAbilityUntil or 0)>CurTime() or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p)) then return false end
    local kit=HS2_KitOf(p)
    local use=kit and kit.Use and kit.Use[slot]
    if not use or not kit.slots or not kit.slots[slot] or HS2_KitCDLeft(p,slot)>0 or HS2_KitUsesLeft(p,slot)==0 then return false end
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
    s.aimTarget=enemy; s.aimUntil=now+0.5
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
function meleeReach(p,v)
    if p:GetNWString("HS2_CharID","")=="Michael_Myers" then return 75 end
    local vol=HS2_MeleeVolume and HS2_MeleeVolume(p)
    local mins,maxs=v:GetHull()
    if v:Crouching() then mins,maxs=v:GetHullDuck() end
    local radius=math.max(math.abs(mins.x),math.abs(mins.y),maxs.x,maxs.y)
    return vol and math.max(25,vol.maxs.x+radius-8) or math.Clamp(cvnum("hs2_pill_melee_range",95)+radius,35,180)
end
function meleeReady(p,v)
    if not sight(p,v) then return false end
    if p:GetNWString("HS2_CharID","")=="Michael_Myers" then return p:GetPos():DistToSqr(v:GetPos())<75^2 end
    if HS2_MeleeTargets then
        for _,target in ipairs(HS2_MeleeTargets(p)) do if target==v then return true end end
        return false
    end
    return p:GetPos():DistToSqr(v:GetPos())<meleeReach(p,v)^2
end
function killerSkills(p,s,enemy,d,now)
    local id=p:GetNWString("HS2_CharID","")
    local visible=d and playing(enemy,TEAM_HS_SURVIVOR) and sight(p,enemy)
    if not visible then enemy=nil; d=nil end
    local pos=p:GetPos()
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    local quiet=not d and (s.seenUntil or 0)<=now
    local frac=staminaFraction(p)
    local function input(name,key,delay,slot,event)
        return pillInput(p,s,pill,id,name,event or "PlayerButtonDown",key,now,delay,slot)
    end
    local function secondary(name,delay,slot)
        return input(name,IN_ATTACK2,delay,slot,"KeyPress")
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
        if H.Loadout and H.UseAbility then
            for slot=1,3 do
                local def=H.Loadout(p,slot)
                if def and ((def.id=="blackout" and chase(120,600)))
                    and p:GetNW2Float("HK.CD."..def.id,0)<=now and can("Myers "..def.id) then
                    if skillCall(s,"Myers "..def.id,now,5,H.UseAbility,p,slot) then return end
                end
            end
        end
        if chase(25,80) and can("Myers grab") and isfunction(HalloweenKnifeTryGrab) and aim()
            and (not H.StalkTier or H.StalkTier(p,enemy)>=1) then
            if skillCall(s,"Myers grab",now,12,HalloweenKnifeTryGrab,p) then return end
        end
        if chase(25,75) and can("Myers heavy") and aim() then
            -- Heavy attack via the ordinary SWEP input; no simulated QTE result.
            s.secondaryUntil=now+0.18; s.attackUntil=0
            markSkill(s,"Myers heavy",now,4,true,"command queued")
        end
        return
    end
    if id=="killer_default" then return end
    if not IsValid(pill) or not pill.formTable or pill:GetPillForm()~=killerForms[id] or pill.animFreeze or pill.plyFrozen or pill.locked then return end
    if id=="Nosey" or id=="Pumpkin_Rabbit" or id=="The_Witch_Sheep" or id=="Indoraptor" then return
    elseif id=="Ignited_Bonnie" then
        if chase(200,850) and frac>0.25 and clearCharge(p,enemy) and can("Bonnie rush",1) and aim() then input("Bonnie rush",KEY_R,5,1) end
    elseif id=="Sonic_EXE" then
        if chase(170,680) and frac>0.25 and clearCharge(p,enemy) and can("EXE dash",1) and aim() then
            secondary("EXE dash",5,1)
        elseif quiet and p:OnGround() and p:GetVelocity():Length2D()<180 and (not pill.trapPoint or #pill.trapPoint<6)
            and (not pill.trapPoint or separatedFrom(pill.trapPoint,pos,380)) and can("EXE trap") then
            placed("EXE trap",22,IN_RELOAD,nil,"KeyPress")
        end
    elseif id=="The_Aka_Manto" then
        -- Do not toggle invisibility off every think tick; let the pack end it.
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
            if secondary("EYX ghost",8,1) then s.eyxInvisibleAt=now end
        end
        if p.isInvisible and not s.eyxInvisibleAt then s.eyxInvisibleAt=now end
    elseif id=="Ao_Oni" then
        -- HS2's normal R opens a picker. Use the same validated transformation function
        -- with a visible living survivor, never generate a fake network message.
        local disguised=pill:GetNWBool("OniShapeshifted",false)
        if disguised and chase(0,175) and can("Oni transform",2) and aim() then
            input("Oni transform",IN_RELOAD,5,2,"KeyPress")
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
        if quiet and p:OnGround() and istable(pill.locust_tvtable) and #pill.locust_tvtable<7
            and separatedFrom(pill.locust_tvtable,pos,420) and can("Locust TV",1) then
            placed("Locust TV",15,KEY_1,1)
        end
    elseif id=="Bendy_RedRawn" then
        if chase(85,240) and can("Bendy grasp") and pill:GetNWInt("Ability3_cooldown",0)<=now and aim() then
            input("Bendy grasp",KEY_3,4)
        elseif quiet and p:OnGround() and pill:GetNWInt("Ability2_cooldown",0)<=now
            and istable(pill.InkTable_cardboard) and separatedFrom(pill.InkTable_cardboard,pos,260)
            and can("Bendy cutout") and (not HS2_BendyCanPlace or HS2_BendyCanPlace(pill)) then
            placed("Bendy cutout",14,KEY_2)
        elseif quiet and p:OnGround() and pill:GetNWInt("Ability1_cooldown",0)<=now
            and istable(pill.InkTable_portal) and #pill.InkTable_portal<10 and can("Bendy portal") then
            local eye=p:EyePos()
            for _,off in ipairs({0,90,-90,180}) do
                local ang=Angle(0,p:EyeAngles().y+off,0)
                local tr=util.TraceLine({start=eye,endpos=eye+ang:Forward()*150,mask=MASK_SOLID,filter=filter(p)})
                if tr.HitWorld and not tr.StartSolid and math.abs(tr.HitNormal.z)<0.5
                    and separatedFrom(pill.InkTable_portal,tr.HitPos,330) then
                    p:SetEyeAngles(ang); placed("Bendy portal",18,KEY_1); break
                end
            end
        end
    elseif id=="The_Withered_Bon" then
        if not IsValid(pill.Ragdollentity) and pill:GetNW2Bool("HoldingDownMenu_space_bon",false)
            and s.lastSkill=="Withered shield" and now-(s.lastSkillAt or now)>1.5 then
            input("Withered cancel shield",KEY_V,5); return
        end
        if not IsValid(pill.Ragdollentity) and not pill:GetNWBool("FakePuppet_witheredbon_gentoi",false) then
            if quiet and not pill:GetNW2Bool("HoldingDownMenu_space_bon",false) and can("Withered shield",2) then
                for _,rag in ipairs(ents.FindInSphere(pos,100)) do
                    if IsValid(rag) and rag:GetClass()=="prop_ragdoll" then
                        local tr=util.TraceLine({start=p:EyePos(),endpos=rag:WorldSpaceCenter(),mask=MASK_SOLID,filter=filter(p)})
                        if not tr.Hit or tr.Entity==rag then
                            input("Withered shield",KEY_V,6,2); return
                        end
                    end
                end
            end
            if not pill:GetNW2Bool("HoldingDownMenu_space_bon",false) and (quiet or chase(220,650)) then input("Withered true form",KEY_1,8,1) end
        elseif IsValid(pill.Ragdollentity) and chase(0,150) then
            -- Drop shield before normal M1; the pack owns the drop cooldown.
            input("Withered drop",KEY_V,5)
        end
    elseif id=="Herobrine" then
        return
    end
end
function skillDecision(p,s,enemy,d,now)
    if not abilities:GetBool() or now<(s.skillAt or 0) then return end
    s.skillAt=now+0.65+math.Rand(0,0.2)
    if p:Team()==TEAM_HS_KILLER then killerSkills(p,s,enemy,d,now); return end
    if IsValid(enemy) and not sight(p,enemy) then enemy=nil; d=nil end
    local id=p:GetNWString("HS2_CharID","")
    local frac=staminaFraction(p)
    local function aimAt(e,seconds)
        s.aimTarget=e; s.aimUntil=now+seconds
        p:SetEyeAngles((body(e):WorldSpaceCenter()-p:EyePos()):Angle())
    end
    if id=="survivor_default" then
        if d and d<105 then aimAt(enemy,0.3); useKit(p,1)
        elseif not d and p:Health()<p:GetMaxHealth()-20 then useKit(p,2)
        elseif d and d>450 and d<850 and frac>0.35 then useKit(p,3) end
    elseif id=="survivor_luck" then
        if d and d<850 and d>160 and p:GetNWInt("HS2_LuckCharges",0)>=cvnum("hs2_luck_gun_cost",3) then
            aimAt(enemy,cvnum("hs2_luck_gun_delay",1.5)+0.3); useKit(p,2)
        elseif not d and not p.HS2_LuckAiming then useKit(p,1) end
    elseif id=="survivor_angel" then
        if d and d<240 and p:GetNWBool("HS2_AngelRitOn",false) then useKit(p,1)
        elseif not d and (s.seenUntil or 0)<now then
            -- Place only at a checked, reachable, sheltered position. Never move an existing ritual.
            if not p:GetNWBool("HS2_AngelRitOn",false) and s.ritualGoal and p:OnGround()
                and p:GetPos():DistToSqr(s.ritualGoal)<75*75 and ritualSafe(p,s,p:GetPos(),now) then
                if useKit(p,3) then s.ritualGoal=nil; s.pauseUntil=now+0.9; s.patrol=nil end
            end
            if cover(p,p:GetPos())>=2 and not (s.pauseUntil and s.pauseUntil>now) then
                for _,other in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
                    if other~=p and other.HS2_Dead and not other.HS2_LateJoin then
                        if useKit(p,2,other) then s.pauseUntil=now+1.1; break end
                    end
                end
            end
        end
    elseif id=="survivor_trapper" then
        if d and d<400 then useKit(p,2) end
    elseif id=="survivor_nightguard" then
        if d and d<450 then aimAt(enemy,0.8); useKit(p,3) end

    end
end
-- Local steering uses real player hulls. Never force movement into a blocked corridor.
