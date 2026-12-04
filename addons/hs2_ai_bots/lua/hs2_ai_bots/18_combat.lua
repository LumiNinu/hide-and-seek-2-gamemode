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
    s.searchVisited=nil; s.searchCount=nil; s.searchTry=nil; s.searchAnchor=nil
    extendPursuit(s,now)
end
function lostSearchGoal(p,s,now)
    if not s.lastSeen then return nil end
    if not s.searchGoal and not s.searchAnchor then
        s.searchAnchor=s.lastSeen
        s.searchGoal=s.lastSeen
        if s.memoryLead then
            local q=s.lastSeen+s.memoryLead
            local ray=util.TraceLine({start=s.lastSeen+Vector(0,0,24),endpos=q+Vector(0,0,24),mask=MASK_PLAYERSOLID,filter=filter(p)})
            if not blocked(ray) then s.searchGoal=groundPoint(p,q) or s.lastSeen end
        end
    end
    if s.searchGoal and not navReached(p,s.searchGoal,52) then return s.searchGoal end
    -- Reaching the last sighting begins a bounded corner search.
    local pos=p:GetPos(); local area=s.currentArea
    s.searchVisited=s.searchVisited or {}
    if navValid(area) then s.searchVisited[area:GetID()]=true end
    if s.searchGoal then
        local old=standingNavArea(s.searchGoal) or nearest(s.searchGoal)
        if navValid(old) then s.searchVisited[old:GetID()]=true end
    end
    s.searchGoal=nil
    if (s.searchCount or 0)>=3 or now<(s.searchTry or 0) then return nil end
    s.searchTry=now+0.65
    local anchor=s.searchAnchor or s.lastSeen
    local h=s.memoryLead or p:GetVelocity()
    local heading=Vector(h.x,h.y,0)
    if heading:Length2D()<5 then heading=p:EyeAngles():Forward(); heading.z=0 end
    heading:Normalize()
    local best,score
    if navValid(area) then
        local queue={{a=area,depth=0}}; local seen={[area:GetID()]=true}; local i=1
        local step=p:GetStepSize()
        while i<=#queue and i<=24 do
            local node=queue[i]; i=i+1
            local a=node.a
            for _,b in ipairs(navInfo(a).adj) do
                if navValid(b) and not seen[b:GetID()] and not b:IsBlocked()
                    and (not s.badEdges or (s.badEdges[a:GetID()..":"..b:GetID()] or 0)<=now)
                    and (canDuck(p) or not navAttr(b,NAV_MESH_CROUCH or 1))
                    and navHeight(a,b)<=step+3 and navHeight(a,b)>=-math.max(step+3,maxDrop:GetFloat()) then
                    seen[b:GetID()]=true
                    local q=b:GetCenter(); local d=(q-pos):Length2D()
                    if q:DistToSqr(anchor)<=700^2 then
                        if node.depth<3 and #queue<24 then queue[#queue+1]={a=b,depth=node.depth+1} end
                        if d>100 and not s.searchVisited[b:GetID()] then
                            local v=(q-pos):GetNormalized():Dot(heading)*160 + math.min(d,360)*0.45-node.depth*18
                            if not score or v>score then best,score=b,v end
                        end
                    end
                end
            end
        end
    end
    local goal=best and placeNavPoint(p,best:GetCenter(),best,false,nil,false)
    if not goal then
        for _,offset in ipairs({0,50,-50,95,-95}) do
            local q=groundPoint(p,pos+Angle(0,heading:Angle().y+offset,0):Forward()*150)
            if q and q:DistToSqr(anchor)<=700^2 and navShortcut(p,q) then goal=q; break end
        end
    end
    if goal then
        s.searchGoal=goal; s.searchCount=(s.searchCount or 0)+1
        s.waypointDetail="chase: around corner"; s.waypointDetailUntil=now+2
    end
    return goal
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
