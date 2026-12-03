-- V13: combat readiness, continuous pursuit and disguise awareness.
function m1Available(p,now)
    if p.OnHold or (p.HS2_OniKillLock or 0)>now or (p.HS2_M1Next or 0)>now or p:GetNWFloat("HS2_M1Ready",0)>now then return false end
    local id=p:GetNWString("HS2_CharID","")
    if id=="The_Aka_Manto" and (p._isSilent or (p._silenceJustEnded and now-p._silenceJustEnded<2) or p._postKillCooldown) then return false end
    if id=="Sonic_EYX" and p.isInvisible then return false end
    if HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p,IN_ATTACK) then return false end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    if IsValid(pill) then
        if pill.animFreeze or pill.plyFrozen or pill.locked or (pill.GetChargeTime and pill:GetChargeTime()~=0) then return false end
        if pill:GetNWBool("OniShapeshifted",false) then return false end
        if id=="The_Withered_Bon" and pill:GetNWBool("FakePuppet_witheredbon_gentoi",false) then return false end
        if id=="Herobrine" and (pill:GetNWBool("HerobrineCloaked",false) or (pill._rpp_last_hitcd or 0)>now
            or (pill.durcdHerobrine_r or 0)>now or (p._rpp_standstilldur or 0)>now
            or p:GetNWInt("DisablePlayerMovement_herobrine_red_stun",0)>now) then return false end
    else
        local w=p:GetActiveWeapon()
        if IsValid(w) then
            if w.GetNextPrimaryFire and w:GetNextPrimaryFire()>now then return false end
            if w.GetSwingFinished and w:GetSwingFinished()>now then return false end
            if w.CanBeginAttack and not w:CanBeginAttack() then return false end
        end
    end
    return true
end
function combatContact(p,v)
    local a,b=p:GetHull(); if p:Crouching() then a,b=p:GetHullDuck() end
    local c,d=v:GetHull(); if v:Crouching() then c,d=v:GetHullDuck() end
    return math.max(12,math.max(math.abs(a.x),math.abs(a.y),b.x,b.y)+math.max(math.abs(c.x),math.abs(c.y),d.x,d.y)+3)
end
-- Remember only real observations, not the live position of a hidden player.
function rememberEnemy(p,s,v,now)
    local pos=v:GetPos()
    if s.memoryEnemy~=v then s.memoryPrev=nil; s.memoryAt=nil; s.memoryLead=nil end
    local dt=now-(s.memoryAt or now)
    if s.memoryPrev and dt>=0.08 and dt<1.0 then
        local vel=(pos-s.memoryPrev)/dt; vel.z=0
        local speed=vel:Length2D()
        s.memoryLead=speed>35 and speed<850 and vel:GetNormalized()*math.min(speed*0.45,100) or nil
    end
    if not s.memoryAt or dt>=0.08 then s.memoryPrev=pos; s.memoryAt=now end
    s.memoryEnemy=v; s.lastSeen=pos; s.seenUntil=now+15; s.searchGoal=nil
end
function lostSearchGoal(p,s,now)
    if not s.lastSeen then return nil end
    if not s.searchGoal then
        s.searchGoal=s.lastSeen
        if s.memoryLead then
            local q=s.lastSeen+s.memoryLead
            local ray=util.TraceLine({start=s.lastSeen+Vector(0,0,24),endpos=q+Vector(0,0,24),mask=MASK_PLAYERSOLID,filter=filter(p)})
            if not blocked(ray) then s.searchGoal=groundPoint(p,q) or s.lastSeen end
        end
    end
    return s.searchGoal
end
-- A disguise is not automatically recognized just because the server knows the team.
function recognizesOni(p,v,visible,aura,now)
    if p:Team()~=TEAM_HS_SURVIVOR or v:GetNWString("HS2_CharID","")~="Ao_Oni" then return true end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(v)
    if not IsValid(pill) then return true end
    local s=state(p); s.oniSeen=s.oniSeen or setmetatable({}, {__mode="k"})
    local mark=s.oniSeen[v] or {}; s.oniSeen[v]=mark
    if not pill:GetNWBool("OniShapeshifted",false) then
        if visible then mark.normalAt=now end
        mark.knownCycle=nil
        return true
    end
    local cycle=pill:GetNWInt("ShapeshiftCooldown",0)
    if (aura or (visible and auraReason(p,v,now))) or (visible and (v:GetNWEntity("HS2_OniAs")==p or (mark.normalAt and math.abs(cycle-mark.normalAt)<=1.6))) then mark.knownCycle=cycle end
    return mark.knownCycle==cycle
end
function oniHiddenTarget(p,s,enemy,now)
    if IsValid(enemy) then s.oniMimic=enemy; s.oniMimicUntil=now+30; s.oniHiddenSince=nil; return end
    if not playing(s.oniMimic,TEAM_HS_SURVIVOR) or (s.oniMimicUntil or 0)<now then return end
    if now<(s.oniCheckAt or 0) then return end
    s.oniCheckAt=now+0.55
    for _,v in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
        if playing(v,TEAM_HS_SURVIVOR) and (p:GetPos():DistToSqr(v:GetPos())<240^2 or sight(v,p)) then
            s.oniHiddenSince=nil; return
        end
    end
    s.oniHiddenSince=s.oniHiddenSince or now
    if now-s.oniHiddenSince>=1.0 then return s.oniMimic end
end
-- Only owned bots receive this knowledge; damage reveals a disguised attacker.
hook.Add("EntityTakeDamage","HS2_StandaloneAI_OniWitness",function(v,dmg)
    if not owned(v) or v:Team()~=TEAM_HS_SURVIVOR or dmg:GetDamage()<=0 then return end
    local a=dmg:GetAttacker()
    if not playing(a,TEAM_HS_KILLER) or a:GetNWString("HS2_CharID","")~="Ao_Oni" then return end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(a)
    if not IsValid(pill) then return end
    local s=state(v); s.oniSeen=s.oniSeen or setmetatable({}, {__mode="k"})
    s.oniSeen[a]={knownCycle=pill:GetNWInt("ShapeshiftCooldown",0),normalAt=CurTime()}
end)
