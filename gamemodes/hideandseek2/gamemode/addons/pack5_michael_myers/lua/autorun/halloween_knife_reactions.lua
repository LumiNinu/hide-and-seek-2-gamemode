if SERVER then AddCSLuaFile() util.AddNetworkString("HalloweenKnife.Reaction") end

local function stunned(ent)
    return IsValid(ent) and ent:GetNW2Float("HalloweenKnife.StunUntil",0) > CurTime()
end

-- Timed input suppression, never Freeze(): unrelated freezes and speed settings stay intact.
hook.Add("StartCommand","HalloweenKnife.VictimInput",function(ply,cmd)
    if not stunned(ply) then return end
    cmd:ClearMovement()
    cmd:SetButtons(bit.band(cmd:GetButtons(),bit.bnot(bit.bor(IN_ATTACK,IN_ATTACK2,IN_JUMP,IN_DUCK,IN_USE,IN_RELOAD))))
end)
hook.Add("SetupMove","HalloweenKnife.VictimMovement",function(ply,mv)
    if HS2_IsEmoting and HS2_IsEmoting(ply) then return end
    if not stunned(ply) then return end
    mv:SetForwardSpeed(0) mv:SetSideSpeed(0) mv:SetUpSpeed(0)
    mv:SetButtons(bit.band(mv:GetButtons(),bit.bnot(bit.bor(IN_JUMP,IN_DUCK))))
end)

hook.Add("SetupMove","HalloweenKnife.VictimSlow",function(p,mv)
    if HS2_IsEmoting and HS2_IsEmoting(p) then return end
 if p:GetNW2Float("HalloweenKnife.SlowUntil",0)<=CurTime() or stunned(p)then return end
 local speed=math.min(mv:GetMaxSpeed(),p:GetWalkSpeed())*.55
 mv:SetMaxSpeed(speed);mv:SetMaxClientSpeed(speed)
 local velocity=mv:GetVelocity();local flat=Vector(velocity.x,velocity.y,0)
 if flat:Length()>speed then flat=flat:GetNormalized()*speed;mv:SetVelocity(Vector(flat.x,flat.y,velocity.z))end
end)
local function flinch(ent,heavy)
    if not IsValid(ent) then return end
    if ent:IsPlayer() then
        local act = heavy and ACT_FLINCH_BACK or ACT_FLINCH
        if ent:SelectWeightedSequence(act) < 0 then act = ACT_MP_GESTURE_FLINCH_CHEST end
        if ent:SelectWeightedSequence(act) >= 0 then ent:AnimRestartGesture(GESTURE_SLOT_FLINCH,act,true) end
    elseif SERVER and ent:IsNPC() and ent.AddGesture then
        local act = heavy and ACT_BIG_FLINCH or ACT_SMALL_FLINCH
        if ent:SelectWeightedSequence(act) >= 0 then ent:AddGesture(act,true) end
    end
end

if CLIENT then
    net.Receive("HalloweenKnife.Reaction",function()
        local ent,heavy = net.ReadEntity(),net.ReadBool()
        flinch(ent,heavy)
        if ent == LocalPlayer() then ent:ViewPunch(Angle(heavy and -4 or -1.2,0,0)) end
    end)
    return
end

local victims = setmetatable({}, {__mode="k"})
function HalloweenKnifeReactionNPCState(ent)
 local saved=victims[ent];return saved and saved.state or ent:GetNPCState()
end
local function release(ent,clearImmunity)
    local saved = victims[ent]
    if not IsValid(ent) then victims[ent]=nil return end
    ent:SetNW2Float("HalloweenKnife.StunUntil",0)
    if clearImmunity then
        ent:SetNW2Float("HalloweenKnife.EscapeUntil",0)
        ent:SetNW2Float("HalloweenKnife.SlowUntil",0)
        ent.HalloweenLightHits = nil ent.HalloweenLastLightHit = nil
    end
    if saved and ent:IsNPC() and ent:Health() > 0 and ent:GetNPCState() == NPC_STATE_SCRIPT and not IsValid(ent:GetNW2Entity("HK.ActionWeapon")) then
        ent:SetNPCState(saved.state)
    end
    victims[ent] = nil
end

function HalloweenKnifeHitReaction(ent,attacker,attack,index,direction)
    if not IsValid(ent) or ent:Health() <= 0 or not (ent:IsPlayer() or ent:IsNPC()) then return end
    if ent:IsPlayer() and math.max(ent.HS2_KitGodUntil or 0, ent.HS2_RunnerShoveProtectUntil or 0, ent:GetNWFloat("HS2_RunnerShoveProtectUntil", 0)) > CurTime() then return end
    local now = CurTime()
    local immune = ent:GetNW2Float("HalloweenKnife.EscapeUntil",0) > now
    if not immune then
        local ending = math.max(ent:GetNW2Float("HalloweenKnife.StunUntil",0),now+attack.stun)
        ent:SetNW2Float("HalloweenKnife.StunUntil",ending)
        if not attack.heavy then ent:SetNW2Float("HalloweenKnife.SlowUntil",ending+1.0)end
        if not attack.heavy then
            local count = now-(ent.HalloweenLastLightHit or -100) > 1.5 and 0 or (ent.HalloweenLightHits or 0)
            count = count+1 ent.HalloweenLightHits=count ent.HalloweenLastLightHit=now
            if count >= 2 then
                -- No light/heavy hit may renew the stun during this escape window.
                ent:SetNW2Float("HalloweenKnife.EscapeUntil",ending+0.65)
                ent:SetNW2Float("HalloweenKnife.SlowUntil",ending)
                ent.HalloweenLightHits=0
            end
        end
        if ent:IsNPC() then
            if not victims[ent] then victims[ent]={state=ent:GetNPCState()} end
            ent:StopMoving() ent:ClearSchedule() ent:SetNPCState(NPC_STATE_SCRIPT)
        else
            victims[ent]=victims[ent] or {}
        end
        local velocity=ent:GetVelocity()
        ent:SetLocalVelocity(Vector(0,0,velocity.z))
    end
    if attack.push then
        local flat=Vector(direction.x,direction.y,0):GetNormalized()
        ent:SetGroundEntity(NULL)
        ent:SetLocalVelocity(flat*attack.push+Vector(0,0,math.max(ent:GetVelocity().z,75)))
    end
    flinch(ent,attack.heavy)
    net.Start("HalloweenKnife.Reaction") net.WriteEntity(ent) net.WriteBool(attack.heavy or false) net.Broadcast()
end

hook.Add("Think","HalloweenKnife.ReleaseVictims",function()
    for ent in pairs(victims) do
        if not IsValid(ent) or ent:Health() <= 0 or not stunned(ent) then release(ent,not IsValid(ent) or ent:Health() <= 0) end
    end
end)
hook.Add("PlayerDeath","HalloweenKnife.VictimDeath",function(ply)release(ply,true)end)
hook.Add("PlayerSilentDeath","HalloweenKnife.VictimSilentDeath",function(ply)release(ply,true)end)
hook.Add("PlayerSpawn","HalloweenKnife.VictimSpawn",function(ply)release(ply,true)end)
