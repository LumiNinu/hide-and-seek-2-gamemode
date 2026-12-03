-- HS2 AI Bots V13 | private module environment
function staminaFraction(p)
    local killer=p:Team()==TEAM_HS_KILLER
    local max=math.max(1,cvnum(killer and "hs2_stamina_killer" or "hs2_stamina_survivor",p.HS2_MaxStamina or 100))
    return math.Clamp((p.HS2_Stamina or p:GetNWFloat("HS2_Stamina",max))/max,0,1)
end
function beginHop(p,s,way,now)
    if s.hop or now<(s.nextJump or 0) or now<(s.hopProbeAt or 0) or s.recover or not canDuck(p) or not p:OnGround() then return false end
    if not jumpAllowed(p,now) then return false end
    s.hopProbeAt=now+0.40+(p:EntIndex()%4)*0.03
    local a=standingNavArea(p:GetPos()) or nearest(p:GetPos())
    if navAttr(a,NAV_MESH_NO_JUMP or 8) then s.jumpDetail="NAV no jump"; s.jumpProbeUntil=now+1; return false end
    local killer=p:Team()==TEAM_HS_KILLER
    local max=math.max(1,cvnum(killer and "hs2_stamina_killer" or "hs2_stamina_survivor",100))
    local drain=cvnum(killer and "hs2_sprint_drain_killer" or "hs2_sprint_drain",10)
    local cost=math.Clamp(cvnum("hs2_jump_stamina_cost",5),0,30)+drain*0.35
    if cvnum("hs2_stamina_enabled",1)~=0 and staminaFraction(p)*max<cost+max*0.12 then s.jumpDetail="jump stamina reserve"; s.jumpProbeUntil=now+1; return false end
    local landing,obstacle,onTop=probeHop(p,way)
    if not landing then s.jumpDetail="hop: "..tostring(obstacle or "unavailable"); s.jumpProbeUntil=now+1; return false end
    if reverseElevation(p,s,landing,now) then return false end
    local dir=landing-p:GetPos(); dir.z=0; dir:Normalize()
    s.hop=makeHopPlan(p,s,landing,obstacle,dir,now,onTop)
    if not s.hop then s.jumpDetail="hop: no run-up"; s.jumpProbeUntil=now+1; return false end
    s.stop=false
    s.jumpDetail=s.hop.prep and "jump run-up" or s.hop.short and "precision hop" or "planned "..math.floor(landing.z-p:GetPos().z).."u rise"
    s.nextJump=now+0.85
    s.detour=nil; s.detourUntil=0; s.duckUntil=0; s.steer=nil
    return true
end
function manageSprint(p,s,want,danger,now)
    local fraction=staminaFraction(p)
    local killer=p:Team()==TEAM_HS_KILLER
    if cvnum("hs2_stamina_enabled",1)==0 then s.recover=false; return want end
    local trait=traits[personality(p)]
    if fraction<= (killer and 0.18 or trait.low) then s.recover=true end
    if fraction>= (killer and 0.62 or trait.high) then s.recover=false end
    -- Emergency reserve only when a survivor is about to be caught.
    local emergency=not killer and danger and danger<150 and fraction>0.12
    return want and (not s.recover or emergency) and fraction>0.05
        and p:GetNWFloat("HS2_NoRunUntil",0)<=now and p:GetNWFloat("HS2_ExhUntil",0)<=now
        and (p.HS2_ExhaustedUntil or 0)<=now
end
