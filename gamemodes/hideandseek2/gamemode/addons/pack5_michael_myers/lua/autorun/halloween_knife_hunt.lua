if SERVER then AddCSLuaFile() end
HalloweenKnifeHunt = HalloweenKnifeHunt or {}
local H = HalloweenKnifeHunt
-- GMod balance values; not claimed to be the original game's complete balance table.
H.Config = {passiveRange=600,passiveSeconds=2,stalkTraceLength=65536,senseSignalRange=1100,stalkSeconds=7,stalkGrace=18,stalkDecay=4,
    pulseRange=1400,pulseDuration=8,blackoutRange=650,blackoutDuration=12,
    observerRange=250,observerDot=.65,nearRadius=200,realityRange=300,realityStun=1.5,focusMultiplier=1.8}
local shapeFlags = bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED)
local shapeNear = CreateConVar("mm_shape_near_radius", "200", shapeFlags,
    "Minimum visible actor distance for entering Shape", 0, 2000)
local shapeObserver = CreateConVar("mm_shape_observer_radius", "250", shapeFlags,
    "Distance for checking whether an actor watches Myers entering Shape", 0, 2000)
H.Abilities = {
    {id="pulse", name="Detection Pulse", name_ru="Импульс обнаружения", name_pt="Pulso de detecção", name_es="Pulso de detección", cooldown=30},
    {id="reality", name="Reality Tear", name_ru="Разлом реальности", name_pt="Fenda da realidade", name_es="Grieta de realidad", cooldown=40},
    {id="blackout", name="Blackout", name_ru="Затмение", name_pt="Apagão", name_es="Apagón", cooldown=45}
}
function H.AbilityName(ability)
    return HS2_TR and HS2_TR(ability.name_ru, ability.name, ability.name_pt, ability.name_es) or ability.name
end
function H.Weapon(p)
    if not IsValid(p) or not p:IsPlayer() or not p:Alive() then return end
    local w=p:GetActiveWeapon()
    if IsValid(w) and w:GetClass()=="weapon_halloween_knife" then return w end
end
function H.Actor(e)
    return IsValid(e) and (e:IsPlayer() or e:IsNPC() or e:IsNextBot()) and e:Health()>0
        and (not e:IsPlayer() or e:Alive())
end
function H.WHViewer(p)
    return HS2_WH_RoundActive() and HS2_WH_IsRoundPlayer(p, TEAM_HS_KILLER) and H.Weapon(p)
end
function H.WHTarget(p, v)
    return v ~= p and HS2_WH_IsRoundPlayer(v) and v:Health() > 0
        and not v:GetNW2Bool("HK.Shape", false)
        and not (v:GetNW2Bool("HK.Victim", false) and v:GetNW2Int("HK.Phase", 0) >= 2)
end
function H.Tier(value) return math.Clamp(math.floor(((value or 0)+.000001)/100),0,3) end
-- Focus points follow the victim's actual skeleton, with bounds fallback for custom rigs.
local focusBones={"ValveBiped.Bip01_Spine2","ValveBiped.Bip01_L_UpperArm","ValveBiped.Bip01_R_Thigh"}
local focusFallback={Vector(0,0,.68),Vector(0,.18,.60),Vector(0,-.12,.32)}
function H.CriticalPosition(v,index)
    index=math.Clamp(index or 1,1,3)
    local bone=v:LookupBone(focusBones[index])
    if bone then
        local pos=v:GetBonePosition(bone)
        if pos and pos:DistToSqr(v:GetPos())>4 then return pos end
    end
    local mins,maxs=v:OBBMins(),v:OBBMaxs();local f=focusFallback[index]
    return v:LocalToWorld(Vector((mins.x+maxs.x)*.5,(maxs.y-mins.y)*f.y,mins.z+(maxs.z-mins.z)*f.z))
end
-- Fixed world-space tolerance; it never widens into a distant aiming cone.
function H.StalkAimWithin(p,v)
    local eye,aim=p:EyePos(),p:GetAimVector()
    local tolerance = v:IsPlayer() and 20 or 8
    local points={v:WorldSpaceCenter()}
    for i=1,3 do points[#points+1]=H.CriticalPosition(v,i)end
    for _,pos in ipairs(points)do
        local d=pos-eye;local along=d:Dot(aim)
        if along>0 and (d-aim*along):LengthSqr()<=tolerance^2 then return true end
    end
    return false
end
function H.CriticalStep(fill,onPoint,dt)
    return math.Clamp(fill+(onPoint and dt/1.15 or -dt*.8),0,1)
end
function H.BloodTier(p) return p:GetNW2Int("HK.BloodTier",0) end
function H.StalkTier(p,v)
    if SERVER then local r=p.HKHuntTargets and p.HKHuntTargets[v];return r and H.Tier(r.value) or 0 end
    return H.Marks and H.Marks[v] and H.Marks[v].tier or 0
end
function H.Cooldown(p,base)return HalloweenKnifeOptions.NoCooldowns:GetBool() and 0 or base end
function H.ShapeCooldown(p)
    -- Recovered CurveTable_Killer_BT_ShapeJump, retained from the installed game.
    return HalloweenKnifeOptions.NoCooldowns:GetBool() and 0 or 15
end
function H.Loadout(p,slot)
    local function value(i)
        if CLIENT then local cv=GetConVar("halloween_knife_ability_slot"..i);return cv and cv:GetInt() or i end
        return tonumber(p:GetInfoNum("halloween_knife_ability_slot"..i,i)) or i
    end
    local id=math.floor(value(slot))
    if id<1 or id>#H.Abilities then return end
    for i=1,slot-1 do
        if math.floor(value(i))==id then return end
    end
    return H.Abilities[id]
end
function H.FinisherAllowed(p,v,choice)
    if choice==1 or choice==2 or choice==4 then return H.StalkTier(p,v)>=1,"Requires Stalk I" end
    if choice==3 then return H.BloodTier(p)>=3,"Requires Bloodthirst III" end
    return false,"Unknown finisher"
end
function H.ShapeRule(reason)
    return reason=="",reason
end
function H.StalkRate(sensing,focus,still)
    return 100/H.Config.stalkSeconds*(sensing and 1 or .2)*(sensing and focus and H.Config.focusMultiplier or 1)*(still and 1.15 or 1)
end
function H.StaminaStep(stamina,regen,exhausted,tier,sprinting,now,dt)
    if tier>0 and sprinting and not exhausted then
        stamina=math.max(0,stamina-(18+tier*3)*dt);regen=now+1+tier*.4
        if stamina<=0 then exhausted=true end
    elseif now>=regen then stamina=math.min(100,stamina+math.max(10,30-tier*6)*dt)end
    if exhausted and stamina>=25 then exhausted=false end
    return stamina,regen,exhausted
end
hook.Add("SetupMove","HalloweenKnife.StalkExhaustion",function(p,mv)
    if HS2_IsEmoting and HS2_IsEmoting(p) then return end
    if p:GetNW2Float("HK.PressureUntil",0)<=CurTime() or not p:GetNW2Bool("HK.PressureExhausted",false)then return end
    local speed=math.min(mv:GetMaxSpeed(),p:GetWalkSpeed())
    mv:SetMaxSpeed(speed);mv:SetMaxClientSpeed(speed)
    local velocity=mv:GetVelocity();local flat=Vector(velocity.x,velocity.y,0)
    if flat:Length()>speed then flat=flat:GetNormalized()*speed;mv:SetVelocity(Vector(flat.x,flat.y,velocity.z))end
end)
function H.CanShape(p)
    if CLIENT then return p:GetNW2Bool("HK.ShapeAllowed",false),p:GetNW2String("HK.ShapeReason","") end
    return H.CheckShape(p)
end
hook.Add("StartCommand","HalloweenKnife.SenseInput",function(p,cmd)
    if p:GetNW2Bool("HK.Sense",false)then
        p.HKFocus=cmd:KeyDown(IN_ATTACK2)
        cmd:RemoveKey(IN_ATTACK)
        -- Preserve focus in the outgoing command; SWEP:CanBeginAttack rejects
        -- attacks during Sense on both realms, and the server strips RMB below.
        if SERVER then cmd:RemoveKey(IN_ATTACK2)end
    else p.HKFocus=false end
end)
if CLIENT then return end

for _,name in ipairs({"HK.HuntAction","HK.LightSample","HK.HuntMarksV2","HK.SenseSignals","HK.PulseTargets"})do util.AddNetworkString(name)end
local actors=setmetatable({}, {__mode="k"})
local hunters=setmetatable({}, {__mode="k"})
local blackouts={}
local lights=setmetatable({}, {__mode="k"})
H.Actors=actors
local function register(e) if IsValid(e) and (e:IsPlayer() or e:IsNPC() or e:IsNextBot())then actors[e]=true end end
for _,e in ipairs(ents.GetAll())do register(e)end
hook.Add("OnEntityCreated","HalloweenKnife.HuntActors",function(e)timer.Simple(0,function()register(e)end)end)
hook.Add("PlayerSpawn","HalloweenKnife.HuntSpawn",register)
function H.BlackoutAt(pos)
    for _,b in ipairs(blackouts)do if b.untilTime>CurTime() and pos:DistToSqr(b.pos)<=H.Config.blackoutRange^2 then return true end end
    return false
end
function H.Visible(p,v)
    local tr=util.TraceLine({start=p:EyePos(),endpos=v:WorldSpaceCenter(),filter=p,mask=MASK_VISIBLE})
    return not tr.Hit or tr.Entity==v
end
function H.CheckShape(p)
    local reason=""
    for e in pairs(actors)do
        if e~=p and H.Actor(e) and not e:GetNW2Bool("HK.Shape",false)then
            local delta=p:WorldSpaceCenter()-e:EyePos();local dist=p:GetPos():Distance(e:GetPos())
            if dist<math.max(shapeNear:GetFloat(),shapeObserver:GetFloat()) and H.Visible(e,p)then
                local tooClose=shapeNear:GetFloat()
                local forward=e:IsPlayer() and e:GetAimVector() or e:GetForward()
                if dist<tooClose then reason="TOO CLOSE";break end
                if dist<shapeObserver:GetFloat() and forward:Dot(delta:GetNormalized())>H.Config.observerDot then reason="YOU ARE WATCHED";break end
            end
        end
    end
    return H.ShapeRule(reason)
end
-- The old light-sample message remains pooled for older clients, but is unused.
function H.AddBlood(p,amount)
    if not H.Weapon(p)then return end
    local old=p:GetNW2Float("HK.Blood",0)
    local value=math.Clamp(old+amount,0,300)
    p:SetNW2Float("HK.Blood",value);p:SetNW2Int("HK.BloodTier",H.Tier(value))
    if H.Feedback and value~=old then
        H.Feedback(p,H.Tier(value)>H.Tier(old) and "blood_tier" or (value<old and "blood_down" or "blood_small"))
    end
end
function H.Record(p,v)
    p.HKHuntTargets=p.HKHuntTargets or setmetatable({}, {__mode="k"})
    local r=p.HKHuntTargets[v]
    if not r then r={value=0,last=CurTime(),markUntil=0};p.HKHuntTargets[v]=r end
    return r
end
function H.AdvanceStalk(p,v,r,amount,cap)
    local tier=H.Tier(r.value)
    r.value=math.max(r.value,math.min(cap or 300,r.value+amount))
    local newTier=H.Tier(r.value)
    if newTier>tier then
        H.AddBlood(p,12*(newTier-tier))
        if H.Feedback then H.Feedback(p,"stalk_tier"..newTier)end
    end
end
function H.UpdateCritical(p,v,r,dt)
    local tolerance = v:IsPlayer() and 20 or 8
    local index=r.criticalIndex or 1
    local pos=H.CriticalPosition(v,index);local delta=pos-p:EyePos()
    local aim=p:GetAimVector();local along=delta:Dot(aim)
    local onPoint=along>0 and (delta-aim*along):LengthSqr()<=tolerance^2
    if onPoint then
        local tr=util.TraceLine({start=p:EyePos(),endpos=pos,filter=p,mask=MASK_VISIBLE})
        onPoint=not tr.Hit or tr.Entity==v
    end
    r.criticalFill=H.CriticalStep(r.criticalFill or 0,onPoint,dt*(p.HKFocus and H.Config.focusMultiplier or 1))
    if r.criticalFill>=1 then
        H.AdvanceStalk(p,v,r,20)
        p:SetNW2Float("HK.CriticalPopAt",CurTime());p:SetNW2Vector("HK.CriticalPopPosition",pos)
        r.criticalFill=0;r.criticalIndex=index%3+1
        if H.Feedback then H.Feedback(p,"critical_pop")end
    end
    p:SetNW2Int("HK.CriticalIndex",r.criticalIndex or index)
    p:SetNW2Float("HK.CriticalProgress",r.criticalFill)
end
local function available(p)
    local w=H.Weapon(p)
    return w and not p:InVehicle() and not p:IsFrozen() and p:GetNW2Float("HalloweenKnife.StunUntil",0)<=CurTime()
        and not IsValid(p:GetNW2Entity("HK.ActionWeapon")) and w:GetSwingFinished()<=CurTime()
        and not (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p))
end
-- Sample the command's aim while player hitboxes are rewound to what the
-- hunter saw. Think traces alone miss a sprinting player at network latency.
hook.Add("StartCommand","HalloweenKnife.StalkAimSample",function(p,cmd)
    if not p:GetNW2Bool("HK.Sense",false) or not available(p)
        or p:GetNW2Bool("HK.Shape",false)then p.HKStalkAimSample=nil;return end
    local now=CurTime()
    if p.HKStalkAimSample and now-p.HKStalkAimSample.at<.03 then return end
    local eye=p:EyePos()
    p:LagCompensation(true)
    local tr=util.TraceLine({start=eye,endpos=eye+cmd:GetViewAngles():Forward()*H.Config.stalkTraceLength,filter=p,mask=MASK_SHOT})
    p:LagCompensation(false)
    local v=tr.Entity
    p.HKStalkAimSample={at=now,target=H.Actor(v) and not v:GetNW2Bool("HK.Shape",false) and v or nil}
end)
function H.CommandStalkTarget(p,now)
    local sample=p.HKStalkAimSample
    if not sample or now-sample.at>.1 then return end
    local v=sample.target
    if H.Actor(v) and not v:GetNW2Bool("HK.Shape",false) and H.Visible(p,v)then return v end
end
local function sense(p)
    if p:GetNW2Bool("HK.Sense",false)then
        local w=H.Weapon(p)
        if w then w.HKAfterSense=true;w:SetNW2Bool("HK.RequireAttackRelease",true)end
        p:SetNW2Bool("HK.Sense",false);return true
    end
    if not available(p) or p:GetNW2Bool("HK.Shape",false)then return false end
    p:SetNW2Bool("HK.Sense",true);return true
end
H.ToggleSense=sense
function H.UseAbility(p,slot)
    if not available(p) then return false end
    local def=H.Loadout(p,slot);if not def then return false end
    local now=CurTime();local key="HK.CD."..def.id
    if not HalloweenKnifeCooldownReady(p:GetNW2Float(key,0))then if H.Feedback then H.Feedback(p,"ability_cooldown")end;return false end
    if p:GetNW2Bool("HK.Shape",false) and def.id~="reality" then return false end
    if def.id=="reality"then
        local leaving=p:GetNW2Bool("HK.Shape",false)
        if not HalloweenKnifeToggleShape(p,true)then return false end
        for v in pairs(actors)do
            if leaving and v~=p and H.Actor(v) and not v:GetNW2Bool("HK.Shape",false)
                and not IsValid(v:GetNW2Entity("HK.ActionWeapon"))
                and v:GetPos():DistToSqr(p:GetPos())<=H.Config.realityRange^2 and H.Visible(p,v)
                and HalloweenKnifeHitReaction then
                HalloweenKnifeHitReaction(v,p,{heavy=true,stun=H.Config.realityStun},0,(v:GetPos()-p:GetPos()):GetNormalized())
            end
        end
        p:SetNW2Float("HK.RealityAt",now)
    elseif def.id=="pulse"then
        if not H.WHViewer(p) then return false end
        local targets = {}
        for _, v in ipairs(player.GetAll()) do
            if H.WHTarget(p, v) then
                targets[#targets + 1] = v
                H.Record(p, v).markUntil = now + H.Config.pulseDuration
                if H.Feedback then H.Feedback(v, "pulse_victim") end
            end
        end
        p:SetNW2Float("HK.PulseUntil", now + H.Config.pulseDuration)
        net.Start("HK.PulseTargets")
        p.HKPulseTargets = HS2_WH_WriteSnapshot(targets)
        net.Send(p)
        p:SetNW2Float("HK.PulseAt",now)
    elseif def.id=="blackout"then
        blackouts[#blackouts+1]={pos=p:GetPos(),untilTime=now+H.Config.blackoutDuration}
        p:SetNW2Float("HK.BlackoutUntil",now+H.Config.blackoutDuration)
        -- Only switch supported live lights with a readable original state.
        -- Static baked lightmaps cannot be switched off by an SWEP.
        for _,e in ipairs(ents.FindInSphere(p:GetPos(),H.Config.blackoutRange))do
            if e:GetClass()=="light_dynamic" then
                local on=e:GetInternalVariable("m_bOn")
                if on==true or on==1 or lights[e]then
                    lights[e]=math.max(lights[e] or 0,now+H.Config.blackoutDuration);e:Fire("TurnOff","",0)
                end
            end
        end
    end
    if def.id=="reality" and HS2_SendAttackVolume then
        HS2_SendAttackVolume(p,{origin=p:GetPos(),radius=H.Config.realityRange},1)
    end
    p:SetNW2Bool("HK.Sense",false)
    p:SetNW2Float(key,now+H.Cooldown(p,def.cooldown))
    if H.Feedback then H.Feedback(p,def.id)end
    return true
end
net.Receive("HK.HuntAction",function(_,p)
    if not H.Weapon(p) or (p.HKHuntInputAt or 0)>CurTime()then return end
    p.HKHuntInputAt=CurTime()+.12
    local action=net.ReadUInt(3)
    if action==0 then sense(p)elseif action<=3 then H.UseAbility(p,action)end
end)
-- Transmit only the players the viewer may see through walls.
hook.Add("SetupPlayerVisibility", "HalloweenKnife.HuntVisibility", function(p)
    if not H.WHViewer(p) then return end
    local now = CurTime()
    if p:GetNW2Float("HK.PulseUntil", 0) > now then
        for _, v in ipairs(player.GetAll()) do
            if H.WHTarget(p, v) and HS2_WH_SnapshotMatches(p.HKPulseTargets, v) then HS2_WH_AddPlayerVisibility(v) end
        end
    elseif not p:GetNW2Bool("HK.Shape", false) then
        local selected = p:GetNW2Entity("HK.StalkTarget")
        for v, r in pairs(p.HKHuntTargets or {}) do
            if v ~= selected and H.WHTarget(p, v) and r.markUntil > now and H.Tier(r.value) > 0 then
                HS2_WH_AddPlayerVisibility(v)
            end
        end
    end
end)
local nextUpdate=0
-- Passive stage I follows the visible forward field, not actors behind Myers.
function H.PassiveView(p,v)
    local now=CurTime()
    if p.HKPassiveViewAt~=now then p.HKPassiveViewAt=now;p.HKPassiveViewCache={}end
    local cached=p.HKPassiveViewCache[v];if cached~=nil then return cached end
    -- Use the target eye point: a nearby chest can sit far below the aim line.
    local delta=v:EyePos()-p:EyePos()
    local visible=p:GetAimVector():Dot(delta:GetNormalized())>=.5 and H.Visible(p,v)
    p.HKPassiveViewCache[v]=visible
    return visible
end
hook.Remove("Think","HalloweenKnife.HuntUpdate")
timer.Create("HalloweenKnife.HuntUpdate",.2,0,function()
    local now=CurTime();local dt=.2
    for e in pairs(actors)do if not IsValid(e)then actors[e]=nil end end
    for e,ending in pairs(lights)do
        if not IsValid(e)then lights[e]=nil
        elseif now>=ending then e:Fire("TurnOn","",0);lights[e]=nil end
    end
    for i=#blackouts,1,-1 do if blackouts[i].untilTime<=now then table.remove(blackouts,i)end end
    for _,p in ipairs(player.GetAll())do
        local w=H.Weapon(p)
        local inBlackout=H.BlackoutAt(p:GetPos());p:SetNW2Bool("HK.InBlackout",inBlackout)
        if inBlackout and p:FlashlightIsOn()then p:Flashlight(false)end
        if w then
            hunters[p]=true
            if not available(p) or p:GetNW2Bool("HK.Shape",false)then p:SetNW2Bool("HK.Sense",false)end
            local allowed,reason=H.CheckShape(p)
            p:SetNW2Bool("HK.ShapeAllowed",allowed);p:SetNW2String("HK.ShapeReason",reason)
            if available(p) and not p:GetNW2Bool("HK.Shape",false) and not p:GetNW2Bool("HK.Sense",false) then
                for v in pairs(actors)do
                    if v~=p and H.Actor(v) and not v:GetNW2Bool("HK.Shape",false)
                      and v:GetPos():DistToSqr(p:GetPos())<=H.Config.passiveRange^2 and H.PassiveView(p,v)then
                        p:SetNW2Float("HK.NearVisibleUntil",now+1)
                        local r=H.Record(p,v)
                        H.AdvanceStalk(p,v,r,100/H.Config.passiveSeconds*dt,100)
                        r.last=now;r.markUntil=now+8
                        v:SetNW2Float("HK.StalkedUntil",now+.6)
                    end
                end
            end
            local target;local best=p:GetNW2Bool("HK.Sense",false) and .97 or .90
            local sensing=p:GetNW2Bool("HK.Sense",false)
            if sensing then target=H.CommandStalkTarget(p,now);if target then best=2 end end
            -- A calf/arm focus point can be outside the old chest-only cone at close range.
            if not target and (sensing or (available(p) and not p:GetNW2Bool("HK.Shape",false)))then
                local tr=util.TraceLine({start=p:EyePos(),endpos=p:EyePos()+p:GetAimVector()*H.Config.stalkTraceLength,filter=p,mask=MASK_SHOT})
                if H.Actor(tr.Entity) and not tr.Entity:GetNW2Bool("HK.Shape",false)then target=tr.Entity;best=2 end
            end
            -- A direct trace already wins over every cone candidate (dot <= 1).
            if best<1 and (sensing or (available(p) and not p:GetNW2Bool("HK.Shape",false)))then
                for v in pairs(actors)do if v~=p and H.Actor(v) and not v:GetNW2Bool("HK.Shape",false)then
                    local delta=v:WorldSpaceCenter()-p:EyePos();local aim=p:GetAimVector()
                    if not sensing then
                        -- Nearby passive observation is based on horizontal facing,
                        -- not a ray that passes above a short victim's chest.
                        delta.z=0;aim=Vector(aim.x,aim.y,0):GetNormalized()
                    end
                    local dot=aim:Dot(delta:GetNormalized())
                    if dot>best and (sensing and H.StalkAimWithin(p,v) or (not sensing and delta:LengthSqr()<=H.Config.passiveRange^2 and dot>.90)) and H.Visible(p,v)then target=v;best=dot end
                end end
            end
            if target and not sensing and target:GetPos():DistToSqr(p:GetPos())>H.Config.passiveRange^2 then target=nil end
            if target then
                local r=H.Record(p,target)
                if available(p) and not p:GetNW2Bool("HK.Shape",false) and not sensing
                    and target:GetPos():DistToSqr(p:GetPos())<=600^2 and H.Visible(p,target)
                    and p:GetVelocity():Length2D()>60
                    and p:GetVelocity():Dot((target:GetPos()-p:GetPos()):GetNormalized())>25 then
                    if HalloweenKnifeChase then HalloweenKnifeChase.Contact(p,target)end
                end
                target:SetNW2Float("HK.StalkedUntil",now+.6)
                local rate=H.StalkRate(sensing,p.HKFocus,p:GetVelocity():Length2D()<10)
                if sensing then H.AdvanceStalk(p,target,r,rate*dt,300)end
                r.last=now;r.markUntil=now+5+H.Tier(r.value)*3
                if sensing and r.value<300 then H.UpdateCritical(p,target,r,dt)
                else r.criticalFill=0;p:SetNW2Float("HK.CriticalProgress",0);p:SetNW2Int("HK.CriticalIndex",0)end
            else
                p:SetNW2Float("HK.CriticalProgress",0);p:SetNW2Int("HK.CriticalIndex",0)
            end
            if sensing and now>=(p.HKNextSenseSignals or 0)then
                p.HKNextSenseSignals=now+.9
                local signals={}
                for v in pairs(actors)do
                    if #signals<8 and v~=p and H.Actor(v) and not v:GetNW2Bool("HK.Shape",false)
                        and v:GetPos():DistToSqr(p:GetPos())<=H.Config.senseSignalRange^2 then
                        local speed=v:GetVelocity():Length2D()
                        if speed>15 then signals[#signals+1]={pos=v:WorldSpaceCenter(),strength=math.Clamp(speed/250,.25,1)}end
                    end
                end
                net.Start("HK.SenseSignals");net.WriteUInt(#signals,4)
                for _,s in ipairs(signals)do net.WriteVector(s.pos);net.WriteFloat(s.strength)end
                net.Send(p)
            end
            p:SetNW2Entity("HK.StalkTarget",target or NULL)
            p:SetNW2Bool("HK.StalkHasTarget",target~=nil)
            p:SetNW2Float("HK.StalkProgress",target and H.Record(p,target).value or 0)
            local marks={}
            for v,r in pairs(p.HKHuntTargets or {})do
                if not H.Actor(v)then p.HKHuntTargets[v]=nil
                else
                    local observed=not p:GetNW2Bool("HK.Shape",false) and H.PassiveView(p,v)
                    if observed then r.last=now;r.markUntil=now+8 end
                    if not observed and now-r.last>H.Config.stalkGrace then r.value=math.max(0,r.value-H.Config.stalkDecay*dt)end
                    if v~=target then r.criticalFill=math.max(0,(r.criticalFill or 0)-dt*.8)end
                    local tier=H.Tier(r.value)
                    if tier>0 then
                        v:SetNW2Float("HK.PressureUntil",now+.6)
                        v:SetNW2Int("HK.PressureTier",math.max(tier,(v.HKPressureTick==now and v:GetNW2Int("HK.PressureTier",0) or 0)))
                        v.HKPressureTick=now
                    end
                    if #marks<64 and (tier>0 or r.markUntil>now)then marks[#marks+1]={v=v,tier=tier,untilTime=r.markUntil,progress=r.value}end
                    if r.value==0 and r.markUntil<now and now-r.last>30 then p.HKHuntTargets[v]=nil end
                end
            end
            net.Start("HK.HuntMarksV2");net.WriteUInt(#marks,7)
            for _, r in ipairs(marks) do
                net.WriteEntity(r.v)
                net.WriteUInt(r.tier, 2)
                net.WriteFloat(r.untilTime)
                net.WriteFloat(r.progress)
                net.WriteUInt(r.v:GetNWInt("HS2_WHLife", 0), 16)
            end
            net.Send(p)
        elseif hunters[p]then
            hunters[p]=nil;p:SetNW2Bool("HK.Sense",false);p.HKHuntTargets=nil
            p:SetNW2Entity("HK.StalkTarget",NULL);p:SetNW2Bool("HK.StalkHasTarget",false);p:SetNW2Float("HK.StalkProgress",0)
            net.Start("HK.HuntMarksV2");net.WriteUInt(0,7);net.Send(p)
        end
        local tier=p:GetNW2Float("HK.PressureUntil",0)>now and p:GetNW2Int("HK.PressureTier",0) or 0
        if tier>0 or p.HKPressureFuel then
            local fuel,regen,exhausted=H.StaminaStep(p.HKPressureFuel or 100,p.HKPressureRegen or 0,p.HKPressureExhausted or false,
                tier,p:KeyDown(IN_SPEED) and p:GetVelocity():Length2D()>15,now,dt)
            p.HKPressureFuel=fuel;p.HKPressureRegen=regen;p.HKPressureExhausted=exhausted
            p:SetNW2Float("HK.PressureStamina",fuel);p:SetNW2Bool("HK.PressureExhausted",tier>0 and exhausted)
            if tier==0 and fuel>=100 then p.HKPressureFuel=nil end
        end
    end
end)
hook.Add("PlayerSwitchFlashlight","HalloweenKnife.BlackoutFlashlight",function(p,on)
    if on and H.BlackoutAt(p:GetPos())then return false end
end)
hook.Add("EntityTakeDamage","HalloweenKnife.HuntDamage",function(v,d)
    local attacker=d:GetAttacker()
    -- Includes world impacts/physics credited to a Shape player: dash is traversal only.
    if IsValid(attacker) and attacker:IsPlayer() and attacker:GetNW2Bool("HK.Shape",false)then
        d:SetDamage(0);d:SetDamageForce(vector_origin);return true
    end
    if HalloweenKnifeMyersDamage then local handled=HalloweenKnifeMyersDamage(v,d);if handled~=nil then return handled or nil end end
end)
local function killed(v,attacker)
    if not H.Weapon(attacker) or v.HKHuntKillAwarded then return end
    v.HKHuntKillAwarded=true
    if attacker:GetNW2Int("HK.Phase",0)~=2 and attacker:GetNW2Int("HK.Phase",0)~=3 then attacker:SetNW2Float("HK.KillMusicUntil",CurTime()+4)end
    H.AddBlood(attacker,20+H.StalkTier(attacker,v)*15+(v.HKExecutionReward or 0))
end
hook.Add("OnNPCKilled","HalloweenKnife.HuntNPCKill",function(v,a)killed(v,a)end)
hook.Add("PlayerDeath","HalloweenKnife.HuntPlayerKill",function(v,_,a)killed(v,a)end)
local function reset(p)
    p:SetNW2Float("HK.ChaseUntil",0);p:SetNW2Float("HK.KillMusicUntil",0)
    p.HKStalkAimSample=nil
    p.HKHuntTargets=nil;p.HKLightSample=nil;p.HKHuntKillAwarded=nil;p.HKExecutionReward=nil
    p:SetNW2Bool("HK.Sense",false);p:SetNW2Float("HK.Blood",0);p:SetNW2Int("HK.BloodTier",0)
    p:SetNW2Float("HK.PressureUntil",0);p:SetNW2Entity("HK.StalkTarget",NULL);p:SetNW2Bool("HK.StalkHasTarget",false)
    p.HKPressureFuel=nil;p.HKPressureRegen=nil;p.HKPressureExhausted=nil;p:SetNW2Bool("HK.PressureExhausted",false)
    for hunter in pairs(hunters)do if hunter.HKHuntTargets then hunter.HKHuntTargets[p]=nil end end
end
hook.Add("PlayerSpawn","HalloweenKnife.HuntReset",reset)

local function ClearHuntWH(p)
    if not IsValid(p) then return end
    p.HKPulseTargets = nil
    p:SetNW2Float("HK.PulseUntil", 0)
    if p.HKHuntTargets then
        for _, record in pairs(p.HKHuntTargets) do record.markUntil = 0 end
    end
    for hunter in pairs(hunters) do
        if hunter.HKHuntTargets then hunter.HKHuntTargets[p] = nil end
    end
end
hook.Add("PlayerSpawn", "HalloweenKnife.ClearHuntWH", ClearHuntWH)
hook.Add("PlayerDeath", "HalloweenKnife.ClearHuntWH", ClearHuntWH)
hook.Add("PlayerDisconnected", "HalloweenKnife.ClearHuntWH", ClearHuntWH)
hook.Add("OnPlayerChangedTeam", "HalloweenKnife.ClearHuntWH", ClearHuntWH)
hook.Add("PlayerChangedTeam", "HalloweenKnife.ClearHuntWH", ClearHuntWH)
hook.Add("HS2_RoundEnd", "HalloweenKnife.ClearHuntWH", function()
    for _, p in ipairs(player.GetAll()) do ClearHuntWH(p) end
end)
hook.Add("HalloweenKnifeStopped","HalloweenKnife.SenseStop",function(p)p:SetNW2Bool("HK.Sense",false)end)
hook.Add("PostCleanupMap","HalloweenKnife.BlackoutCleanup",function()blackouts={};lights=setmetatable({}, {__mode="k"})end)
