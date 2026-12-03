-- V19: directional vision and event-based hearing, never tracking a hidden entity.
visionFOV=CreateConVar("hs2_ai_fov","120",FCVAR_ARCHIVE,"Horizontal vision cone",60,170)
hearingEnabled=CreateConVar("hs2_ai_hearing","1",FCVAR_ARCHIVE,"Hear actual server sound events",0,1)
function inVisionCone(p,other)
    local dir=other:GetPos()-p:GetPos(); dir.z=0
    if dir:Length2D()<1 then return true end
    local forward=p:EyeAngles():Forward(); forward.z=0
    if forward:Length2D()<0.01 then return false end
    return forward:GetNormalized():Dot(dir:GetNormalized())>=math.cos(math.rad(visionFOV:GetFloat()*0.5))
end
local patterns={"footstep","player/footsteps/","bon_walkstep","bon_runstep","circlestep","ds.oni","redrawn_step","locust_body_step","ignitedones/step_","redimated/herobrine/step","nexus/indoraptor/step","gentoi/witheredbon/step"}
local recent=setmetatable({}, {__mode="k"})
local function footSound(data)
    local name=string.lower(tostring(data.SoundName or "").." "..tostring(data.OriginalSoundName or ""))
    for _,pattern in ipairs(patterns) do if name:find(pattern,1,true) then return true end end
    return false
end
hook.Add("EntityEmitSound","HS2_AI_HearingV19",function(data)
    if not hearingEnabled:GetBool() or not enabled:GetBool() or not ready() or not active() or not footSound(data) then return end
    if (tonumber(data.Volume) or 1)<=0.04 or bit.band(data.Flags or 0,SND_STOP or 4)~=0 then return end
    local e=data.Entity
    if not IsValid(e) then return end
    local source=e:IsPlayer() and e or HS2_KitKillerOf and HS2_KitKillerOf(e)
    if not IsValid(source) and isfunction(e.GetPillUser) then source=e:GetPillUser() end
    if not IsValid(source) or not source:IsPlayer() or not source:Alive() or source:Crouching() then return end
    if source:Team()==TEAM_HS_KILLER and HS2.IsKillerConcealed and HS2.IsKillerConcealed(source) then return end
    local now=CurTime()
    if (recent[source] or 0)>now then return end
    recent[source]=now+0.30
    local q=isvector(data.Pos) and data.Pos or e:GetPos()
    local range=math.Clamp((tonumber(data.SoundLevel) or 75)-40,10,75)*12*math.Clamp(tonumber(data.Volume) or 1,0.15,1)
    for p,s in pairs(states) do
        if owned(p) and p:Alive() and p~=source and ((p:Team()==TEAM_HS_SURVIVOR and source:Team()==TEAM_HS_KILLER) or (p:Team()==TEAM_HS_KILLER and source:Team()==TEAM_HS_SURVIVOR)) then
            local dist=p:GetPos():Distance(q)
            if dist<=range and math.abs(p:GetPos().z-q.z)<130 and (s.hearingAt or 0)<=now then
                s.hearingAt=now+0.45
                local tr=util.TraceLine({start=p:EyePos(),endpos=q+Vector(0,0,20),mask=MASK_SOLID_BRUSHONLY,filter=p})
                if not tr.Hit or dist<=range*0.42 then
                    -- Snapshot with error, not an entity reference or continuously updated coordinates.
                    local error=tr.Hit and 85 or 35
                    s.heardPos=q+Vector(math.Rand(-error,error),math.Rand(-error,error),0)
                    s.heardUntil=now+2.6; s.heardAt=now
                end
            end
        end
    end
end)
function updateSenses(p,s,enemy,now)
    local phase=0
    if cvnum("hs2_chase_enabled",1)~=0 and not GetGlobalBool("HS2_LMS",false) then phase=tonumber(p.HS2_LastChaseLvl) or 0 end
    s.musicPhase=phase
    if IsValid(enemy) then s.alertUntil=0; s.lookYaw=nil; return end
    local heard=hearingEnabled:GetBool() and (s.heardUntil or 0)>now and s.heardPos
    if heard and (s.heardAt or 0)>(s.usedHearingAt or 0) then
        s.usedHearingAt=s.heardAt
        if (s.seenUntil or 0)<=now or not s.lastSeen then
            s.lastSeen=heard; s.seenUntil=now+3.0; s.searchGoal=nil; s.memoryLead=nil; s.memoryEnemy=nil
            s.perception="heard step (estimated)"
        end
        s.lookYaw=(heard-p:GetPos()):Angle().y; s.lookUntil=now+0.7
    elseif phase>=3 and (s.scanLookAt or 0)<=now then
        -- Music gives threat intensity only, not the enemy's position.
        s.scanLookAt=now+math.Rand(2,3.2)
        s.lookYaw=p:EyeAngles().y+(s.lookSide or 1)*145; s.lookSide=-(s.lookSide or 1)
        s.lookUntil=now+0.75
    end
    if phase>=4 then s.alertUntil=now+0.9
    elseif not heard then s.alertUntil=0 end
    if phase>=3 and not s.perception then s.perception="chase music "..phase end
end
