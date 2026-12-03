if SERVER then AddCSLuaFile() end
function HalloweenKnifeCanHarm(victim, attacker)
	if not IsValid(victim) or not IsValid(attacker) then return false end
	-- r21: своих не трогаем. Урон по киллеру и так блокируется режимом, но пак успевал
	-- затащить второго киллера в анимацию убийства — теперь цель даже не выбирается.
	if victim:IsPlayer() and attacker:IsPlayer() and victim:Team() == attacker:Team() then return false end
	if victim:IsPlayer() and math.max(victim.HS2_KitGodUntil or 0, victim.HS2_RunnerShoveProtectUntil or 0, victim:GetNWFloat("HS2_RunnerShoveProtectUntil", 0)) > CurTime() then return false end
	if CLIENT then return true end
	if not victim:IsNPC() or not attacker:IsPlayer() then return true end

	return HalloweenKnifeOptions.KillFriendlies:GetBool() or victim:Disposition(attacker) ~= D_LI
end

function HalloweenKnifeDealDamage(victim, damage)
	local attacker = damage:GetAttacker()
	if not HalloweenKnifeCanHarm(victim, attacker) then return end
	local friendly = victim:IsNPC() and attacker:IsPlayer() and victim:Disposition(attacker) == D_LI
	if not friendly then
		victim:TakeDamageInfo(damage)
		return
	end

	-- Change only this contact, preserving the scenario's relationship afterwards.
	local damageMode = victim:GetInternalVariable("m_takedamage")
	victim:AddEntityRelationship(attacker, D_HT, 99)
	if damageMode == 1 then victim:SetSaveValue("m_takedamage", 2) end
	local ok, message = pcall(victim.TakeDamageInfo, victim, damage)
	if IsValid(victim) then
		if IsValid(attacker) then victim:AddEntityRelationship(attacker, D_LI, 99) end
		if damageMode == 1 then victim:SetSaveValue("m_takedamage", damageMode) end
	end
	if not ok then ErrorNoHaltWithStack(message) end
end

-- Six wound units: a light hit or Stab adds two, a heavy hit adds three.
-- Shared per victim so changing attack type or attacker cannot reset wounds.
function HalloweenKnifeDamageFor(v,heavy)
 if not IsValid(v)then return 0 end
 local options=HalloweenKnifeOptions;local base=heavy and options.HeavyDamage:GetFloat() or options.LightDamage:GetFloat()
 if options.DamageMode:GetInt()==1 then return base end
 if not (v:IsPlayer() or v:IsNPC() or v:IsNextBot())then return base end
 local progress=v.HKKnifeWounds or 0
 local weight=heavy and 3 or 2
 local health=math.max(0,v:Health())
 if progress+weight>=6 then return math.max(health*8,500)end
 local remaining=math.max(1,math.ceil(health*(6-progress-weight)/(6-progress)))
 return math.max(0,health-remaining)
end
function HalloweenKnifeApplyHit(v,d,heavy)
 if not IsValid(v) or not d or not HalloweenKnifeCanHarm(v,d:GetAttacker()) then return end
 local actor=v:IsPlayer() or v:IsNPC() or v:IsNextBot()
 local before=v:Health()
 local protected=v:GetNW2Bool("HK.Shape",false) or (v:IsPlayer() and v.HasGodMode and v:HasGodMode())
 local planned=HalloweenKnifeDamageFor(v,heavy)
 d:SetDamage(planned)
 HalloweenKnifeDealDamage(v,d)
 if not IsValid(v) or not actor or protected or HalloweenKnifeOptions.DamageMode:GetInt()~=0 then return end
 -- At very low HP, zero-damage nonfatal contacts still count without killing early.
 if v:Health()<before or (before>0 and planned==0 and (v.HKKnifeWounds or 0)+(heavy and 3 or 2)<6)then
  v.HKKnifeWounds=(v.HKKnifeWounds or 0)+(heavy and 3 or 2)
 end
end
if SERVER then
 hook.Add("PlayerSpawn","HalloweenKnife.ResetWounds",function(p)if IsValid(p)then p.HKKnifeWounds=nil end end)
 cvars.AddChangeCallback("halloween_knife_damage_mode",function()for _,e in ipairs(ents.GetAll())do if IsValid(e)then e.HKKnifeWounds=nil end end end,"myers/knife/damage-mode")
end
