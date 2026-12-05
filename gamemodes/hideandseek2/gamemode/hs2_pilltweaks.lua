local function HS2_LocalOptimizedHalo(...)
    if HS2_OptimizedHalo then return HS2_OptimizedHalo(...) end
    return halo.Add(...)
end

--[[ HS2 r11: общие правки пиллов режима поверх паков (общий файл: сервер + клиент)
     скорости, присед, ЛКМ (кд + фронтальный хитбокс), камера, оглушение/корни,
     подсветка для всех, Ao Oni (выбор облика, ник при наводке) ]]

function HS2_CVN(name, def)
	local cv = GetConVar(name)
	return cv and cv:GetFloat() or def
end

if SERVER then
 CreateConVar("hs2_attack_hitbox_time","1",FCVAR_ARCHIVE+FCVAR_NOTIFY,"HS2: активная зона и остаточный показ хитбокса удара, секунды",0.1,5)
end

function HS2_ApplyCameraMotion(ply, view)
	if not CLIENT or HS2_IsEmoting(ply) or not IsValid(ply) or ply ~= LocalPlayer() or not istable(view)
		or not isvector(view.origin) or not isangle(view.angles) then return view end

	local intensity = math.Clamp(HS2_CVN("hs2_camera_motion", 0.7), 0, 1.5)
	if intensity <= 0 then return view end

	local dt = math.Clamp(FrameTime(), 0, 0.05)
	local velocity = ply:GetVelocity()
	local maxSpeed = math.max(ply:GetRunSpeed(), 1)
	local target = math.Clamp((velocity:Length2D() - 12) / (maxSpeed * 0.65), 0, 1)
	if not ply:OnGround() then target = target * 0.25 end
	if ply:Crouching() then target = target * 0.45 end

	ply.HS2_CameraMotionStrength = Lerp(math.Clamp(dt * 9, 0, 1), ply.HS2_CameraMotionStrength or 0, target)
	ply.HS2_CameraTravel = (ply.HS2_CameraTravel or 0) + velocity:Length2D() * dt
	local strength = intensity * ply.HS2_CameraMotionStrength
	if strength <= 0.001 then return view end

	local phase = ply.HS2_CameraTravel * 0.018
	local angles = Angle(view.angles.p, view.angles.y, view.angles.r)
	local lateral = math.Clamp(velocity:Dot(angles:Right()) / maxSpeed, -1, 1)
	angles.r = angles.r + lateral * strength * 1.05
	view.angles = angles
	view.origin = view.origin + angles:Up() * math.sin(phase * 2) * strength * 1.15
		+ angles:Right() * math.sin(phase) * strength * 0.45
	view.fov = (view.fov or ply:GetFOV()) + strength * 1.5
	return view
end

function HS2_BendyCardsMax()
	return math.max(1, math.floor(HS2_CVN("hs2_bendy_cards_max", 3)))
end

-- Сколько картонок этого Бенди стоит сейчас: по таблице пака (без удалённых) и по метке на самих
-- картонках. После автообновления таблица пака пересоздавалась пустой, и лимит переставал работать.
function HS2_BendyCardCount(pill)
	if not IsValid(pill) then return 0 end
	local list = pill.InkTable_cardboard
	if not istable(list) then
		list = {}
		pill.InkTable_cardboard = list
	end
	for i = #list, 1, -1 do
		if not IsValid(list[i]) then table.remove(list, i) end
	end
	local tagged = 0
	if SERVER then
		for _, e in ipairs(ents.FindByClass("prop_physics")) do
			if e.HS2_BendyPill == pill then tagged = tagged + 1 end
		end
	end
	return math.max(#list, tagged)
end

--[[ r21: жёсткий лимит картонок Bendy. Пак иногда успевал поставить лишние (событие
     Deploycardboard приходило дважды, или лимит читался до обновления счётчика),
     поэтому раз в две секунды подрезаем всё, что выше hs2_bendy_cards_max. ]]
timer.Create("HS2_BendyCardTrim", 2, 0, function()
	if not SERVER then return end
	local max = HS2_BendyCardsMax()

	for _, pill in ipairs(ents.FindByClass("pill_ent_costume")) do
		if IsValid(pill) and istable(pill.InkTable_cardboard) then
			local list = pill.InkTable_cardboard
			local n = #list

			-- с конца: свежие удаляем первыми, старые оставляем
			for i = n, 1, -1 do
				if n <= max then break end
				local e = list[i]
				if IsValid(e) then e:Remove() end
				table.remove(list, i)
				n = n - 1
			end

			if n ~= (pill:GetNWInt("CardboardCount", -1)) then
				pill:SetNWInt("CardboardCount", n)
			end
		end
	end
end)

-- можно ли поставить ещё одну картонку (проверка и по нажатию, и в момент установки)
function HS2_BendyCanPlace(pill)
	local n = HS2_BendyCardCount(pill)
	if SERVER and IsValid(pill) then pill:SetNWInt("CardboardCount", n) end
	return n < HS2_BendyCardsMax()
end

-- убрать все «фейковые» картонки-превью этого Бенди (если событие пришло дважды, одна оставалась)
function HS2_BendyClearFakes(pill)
	if not IsValid(pill) then return end
	local nw = pill:GetNWEntity("deleteFake_redrawn")
	if IsValid(nw) then nw:Remove() end
	if not SERVER then return end
	for _, e in ipairs(ents.FindByClass("prop_dynamic")) do
		if e.HS2_BendyFake == pill then e:Remove() end
	end
end

if SERVER then
	-- картонки не переживают свой костюм (смена пилла, конец раунда, автообновление)
	hook.Add("EntityRemoved", "HS2_BendyCardsCleanup", function(e)
		if not IsValid(e) or not istable(e.InkTable_cardboard) then return end
		local list = {}
		for _, c in ipairs(ents.FindByClass("prop_physics")) do
			if c.HS2_BendyPill == e then list[#list + 1] = c end
		end
		if #list == 0 then return end
		timer.Simple(0, function()
			for _, c in ipairs(list) do
				if IsValid(c) then c:Remove() end
			end
		end)
	end)
end

-- пиллы киллеров из characters.lua
local function HS2_ModePillSet()
	local set = {}
	for _, c in pairs(HS2_CHARACTERS or {}) do
		if c.role == "killer" and isstring(c.pill) and c.pill ~= "" then set[c.pill] = true end
	end
	return set
end

function HS2_PillOf(ply)
	if not IsValid(ply) or not pk_pills or not isfunction(pk_pills.getMappedEnt) then return nil end
	local ent = pk_pills.getMappedEnt(ply)
	if IsValid(ent) then return ent end
end

local function HS2_IsModePill(ent)
	if not IsValid(ent) or not ent.GetPillForm then return false end
	return HS2_ModePillSet()[ent:GetPillForm()] == true
end

--[[ СКОРОСТИ: ходьба/бег/присед всех пиллов режима берутся из конваров.
     Пак-ный moveMod (через pk_pill_movemod) перезаписывал скорость приседа после
     hs2_movement и давал «рывок → падение до 8.2». Отключаем его у пиллов режима —
     единственная корректная функция скорости остаётся в hs2_movement.lua. ]]
function HS2_SyncPillSpeeds()
	if not pk_pills or not isfunction(pk_pills.getPillTable) then return end
	local walk, run = HS2_KWalkU(), HS2_KRunU()
	local duck = HS2_KmhToU and HS2_KmhToU(GetConVar("hs2_kl_crouch_kmh"):GetFloat()) or 90
	for name in pairs(HS2_ModePillSet()) do
		if name == "PIll_bon_ds_withered" then continue end
		local t = pk_pills.getPillTable(name)
		if istable(t) then
			t.moveSpeed = t.moveSpeed or {}
			t.moveSpeed.walk = walk
			t.moveSpeed.run = run
			t.moveSpeed.ducked = duck
			t.moveMod = nil -- убираем старый конфликтующий модификатор скорости пака
			-- синхронизируем вложенные таблицы moveSpeed (Herobrinemoveset и т.п.),
			-- чтобы пак-Think читал те же конвары и спринт/присед работали у всех
			for _, v in pairs(t) do
				if istable(v) and istable(v.moveSpeed) then
					v.moveSpeed.walk = walk
					v.moveSpeed.run = run
					v.moveSpeed.ducked = duck
				end
			end
		end
	end
end

hook.Add("Initialize", "HS2_SyncPillSpeeds", HS2_SyncPillSpeeds)
timer.Create("HS2_SyncPillSpeeds", 1, 0, HS2_SyncPillSpeeds)

--[[ КОРНИ / ОГЛУШЕНИЕ: NWFloat HS2_RootUntil обнуляет движение (предсказуемо на обоих концах) ]]
hook.Add("SetupMove", "HS2_Root", function(ply, mv)
	if ply:GetNWFloat("HS2_RootUntil", 0) <= CurTime() then return end
	mv:SetForwardSpeed(0)
	mv:SetSideSpeed(0)
	mv:SetUpSpeed(0)
	mv:SetMaxClientSpeed(1)
	mv:SetMaxSpeed(1)
	mv:SetButtons(bit.band(mv:GetButtons(), bit.bnot(bit.bor(IN_JUMP, IN_SPEED))))
	local v = mv:GetVelocity()
	mv:SetVelocity(Vector(0, 0, math.min(v.z, 0)))
end)

--[[ ТИХИЙ ПРИСЕД: шаги в приседе не слышны (и у игроков, и у пиллов) ]]
local function HS2_CrouchSilent(ply)
	return IsValid(ply) and ply:IsPlayer() and (ply:Crouching() or ply:KeyDown(IN_DUCK))
end

hook.Add("PlayerFootstep", "HS2_SilentCrouch", function(ply)
	if HS2_CrouchSilent(ply) then return true end
end)

-- шаги пиллов играет хук пака pk_pill_step: оборачиваем его, чтобы в приседе он молчал
local HS2_PILL_EVENT_STEPS = {
	pill_bonmod = true, PIll_bon_ds_withered = true, PIll_redrawnBendy_ah = true,
	pill_gentoi_nosey = true, PIll_locust_ah = true, pill_onimod = true,
	pill_gentoi_ignitedbonnie = true,
}
local HS2_PILL_STEP_SOUNDS = {
	pill_exemod = { walk = { "dark/exe/footsteps/step1.wav", "dark/exe/footsteps/step2.wav" }, run = { "dark/exe/footsteps/step1.wav", "dark/exe/footsteps/step2.wav" }, level = 75 },
	pill_EYXmod = { walk = { "dark/eyxnew/footsteps/eyx_walk_step01.mp3", "dark/eyxnew/footsteps/eyx_walk_step02.mp3", "dark/eyxnew/footsteps/eyx_walk_step03.mp3", "dark/eyxnew/footsteps/eyx_walk_step04.mp3" }, run = { "dark/eyxnew/footsteps/eyx_run_step01.mp3", "dark/eyxnew/footsteps/eyx_run_step02.mp3", "dark/eyxnew/footsteps/eyx_run_step03.mp3", "dark/eyxnew/footsteps/eyx_run_step04.mp3" }, level = 75 },
	pill_pakamanto = { walk = { "slender/aka_manto/footstep/tile1.mp3", "slender/aka_manto/footstep/tile2.mp3", "slender/aka_manto/footstep/tile3.mp3", "slender/aka_manto/footstep/tile4.mp3" }, run = { "slender/aka_manto/footstep/tile1.mp3", "slender/aka_manto/footstep/tile2.mp3", "slender/aka_manto/footstep/tile3.mp3", "slender/aka_manto/footstep/tile4.mp3" }, level = 67, walkVolume = 0.4 },
	rpp_herobrine = { walk = { "redimated/herobrine/step1.wav", "redimated/herobrine/step2.wav", "redimated/herobrine/step3.wav", "redimated/herobrine/step4.wav" }, run = { "redimated/herobrine/step1.wav", "redimated/herobrine/step2.wav", "redimated/herobrine/step3.wav", "redimated/herobrine/step4.wav" }, level = 75 },
	pill_indo = { walk = { "nexus/indoraptor/small_step1.mp3", "nexus/indoraptor/small_step2.mp3", "nexus/indoraptor/small_step3.mp3", "nexus/indoraptor/small_step4.mp3" }, run = { "nexus/indoraptor/small_step1.mp3", "nexus/indoraptor/small_step2.mp3", "nexus/indoraptor/small_step3.mp3", "nexus/indoraptor/small_step4.mp3" }, level = 75 },
}
local function HS2_PillFallbackStep(ply, ent, pos, foot, snd, volume, rf)
	if not IsValid(ply) or not IsValid(ent) then return true end
	local form = ent.formTable or {}
	if form.animFreeze or (ent.stealthDuration or 0) >= CurTime() then return true end
	local id = ent:GetPillForm()
	if HS2_PILL_EVENT_STEPS[id] then return true end
	if not form.muteSteps and form.sounds and form.sounds.step then return true end
	local set = HS2_PILL_STEP_SOUNDS[id]
	local running = ply:GetVelocity():Length2D() > math.max(1, ply:GetWalkSpeed() * 1.15)
	local list = set and (running and set.run or set.walk) or nil
	local path = list and list[math.random(1, #list)] or snd
	if not path then return true end
	local vol = set and (running and 1 or set.walkVolume or 1) or (volume or 1)
	ent:EmitSound(path, pos, set and set.level or 75, math.random(95, 105), vol, CHAN_BODY)
	return true
end

local function HS2_WrapPillStep()
	local t = hook.GetTable().PlayerFootstep
	local fn = t and t.pk_pill_step
	if not isfunction(fn) or HS2_PillStepWrapped == fn then return end
	local wrapped = function(ply, ...)
		if HS2_CrouchSilent(ply) then return true end
		local handled = fn(ply, ...)
		if SERVER and handled == true then
			local ent = HS2_PillOf and HS2_PillOf(ply) or nil
			if IsValid(ent) then return HS2_PillFallbackStep(ply, ent, ...) end
		end
		return handled
	end
	HS2_PillStepWrapped = wrapped
	hook.Add("PlayerFootstep", "pk_pill_step", wrapped)
end
hook.Add("InitPostEntity", "HS2_WrapPillStep", HS2_WrapPillStep)
timer.Simple(0, HS2_WrapPillStep)

--[[ БЕЗОПАСНАЯ ТОЧКА ДЛЯ ХИТБОКСА: тянем хитбокс от from к to и встаём перед стеной ]]
function HS2_SafeHullPos(ent, from, to, filter)
	if not IsValid(ent) then return nil end
	local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
	if ent:IsPlayer() then mins, maxs = ent:GetHull() end
	local flt = { ent }
	for _, e in ipairs(filter or {}) do if IsValid(e) then flt[#flt + 1] = e end end
	local tr = util.TraceHull({ start = from, endpos = to, mins = mins, maxs = maxs, filter = flt, mask = MASK_PLAYERSOLID })
	if tr.StartSolid or tr.AllSolid then
		-- старт уже в стене: остаёмся где есть, если там свободно
		local here = util.TraceHull({ start = ent:GetPos(), endpos = ent:GetPos(), mins = mins, maxs = maxs, filter = flt, mask = MASK_PLAYERSOLID })
		if here.StartSolid then return nil end
		return ent:GetPos()
	end
	return tr.HitPos
end

--[[ ЛКМ ПИЛЛОВ (сервер): кд hs2_pill_m1_cd + фронтальный объём удара как в Forsaken,
     с лаг-компенсацией — на выделенном сервере жертва берётся там, где её видел киллер ]]
function HS2_MeleeVolume(ply)
	local range = HS2_CVN("hs2_pill_melee_range", 95)
	local half = HS2_CVN("hs2_pill_melee_width", 70) / 2
	local hgt = HS2_CVN("hs2_pill_melee_height", 90)
	local _, hmax = ply:GetHull()
	local front = math.max(hmax.x, hmax.y)
	local origin = ply:GetPos()
	local yaw = Angle(0, ply:EyeAngles().y, 0)
	return {
		origin = origin,
		angle = yaw,
		fwd = yaw:Forward(),
		right = yaw:Right(),
		front = front,
		half = half,
		height = math.max(hgt, hmax.z) + 16,
		mins = Vector(-16, -(half + 16), -24),
		maxs = Vector(front + range + 16, half + 16, math.max(hgt, hmax.z) + 16),
	}
end

if SERVER then util.AddNetworkString("HS2_AttackVolumeFX") end

local HS2_ACTIVE_VOLUMES={}

local function HS2_ResolveVolume(ply,volume)
 local yaw=volume.kind==2 and ply:GetAngles().y or ply:EyeAngles().y+(volume.yawOffset or 0)
 local basis=Angle(0,yaw,0)
 local offset=volume.offset
 if not isvector(offset) then
  local delta=volume.origin-ply:GetPos()
  offset=Vector(delta:Dot(basis:Forward()),delta:Dot(basis:Right()),delta.z)
 end
 local origin=ply:GetPos()+basis:Forward()*offset.x+basis:Right()*offset.y+Vector(0,0,offset.z)
 return origin,Angle(volume.pitch or 0,yaw,0)
end

local function HS2_BoxOverlapsTarget(origin,ang,mins,maxs,target)
 local ac=(mins+maxs)*0.5
 local ah=(maxs-mins)*0.5
 local a1,a2,a3=ang:Forward(),ang:Right(),ang:Up()
 local centerA=origin+a1*ac.x+a2*ac.y+a3*ac.z
 local bmins,bmaxs=target:OBBMins(),target:OBBMaxs()
 local bc=(bmins+bmaxs)*0.5
 local bh=(bmaxs-bmins)*0.5
 local bang=target:GetAngles()
 local b1,b2,b3=bang:Forward(),bang:Right(),bang:Up()
 local centerB=target:LocalToWorld(bc)
 local delta=centerB-centerA
 local axes={a1,a2,a3,b1,b2,b3}
 local crosses={{a1,b1},{a1,b2},{a1,b3},{a2,b1},{a2,b2},{a2,b3},{a3,b1},{a3,b2},{a3,b3}}
 for _,pair in ipairs(crosses) do axes[#axes+1]=pair[1]:Cross(pair[2]) end
 for _,axis in ipairs(axes) do
  if axis:LengthSqr()>0.000001 then
   axis:Normalize()
   local ra=ah.x*math.abs(axis:Dot(a1))+ah.y*math.abs(axis:Dot(a2))+ah.z*math.abs(axis:Dot(a3))
   local rb=bh.x*math.abs(axis:Dot(b1))+bh.y*math.abs(axis:Dot(b2))+bh.z*math.abs(axis:Dot(b3))
   if math.abs(delta:Dot(axis))>ra+rb then return false end
  end
 end
 return true
end

local function HS2_SphereOverlapsTarget(origin,radius,target)
 local bmins,bmaxs=target:OBBMins(),target:OBBMaxs()
 local localCenter=target:WorldToLocal(origin)
 local closest=Vector(math.Clamp(localCenter.x,bmins.x,bmaxs.x),math.Clamp(localCenter.y,bmins.y,bmaxs.y),math.Clamp(localCenter.z,bmins.z,bmaxs.z))
 return origin:Distance(target:LocalToWorld(closest))<=radius
end

local function HS2_VolumeTargets(ply,volume)
 local origin,ang=HS2_ResolveVolume(ply,volume)
 local out={}
 for _,v in ipairs(player.GetAll()) do
  if v~=ply and HS2_PillVictimOK and HS2_PillVictimOK(v,ply)
   and (not isfunction(volume.targetFilter) or volume.targetFilter(v)) then
   local center=v:WorldSpaceCenter()
   local inside=volume.kind==1 and HS2_SphereOverlapsTarget(origin,volume.maxs.x,v)
    or volume.kind~=1 and HS2_BoxOverlapsTarget(origin,ang,volume.mins,volume.maxs,v)
   if inside then
    local tr=util.TraceLine({start=ply:WorldSpaceCenter(),endpos=center,mask=MASK_SOLID_BRUSHONLY})
    if not tr.Hit then out[#out+1]=v end
   end
  end
 end
 return out
end

function HS2_MarkActiveVolumeHit(ply,target)
 local active=HS2_ACTIVE_VOLUMES[ply]
 if active and IsValid(target) then active.hit[target]=true end
end

function HS2_ActiveVolumeWasHit(ply,target)
 local active=HS2_ACTIVE_VOLUMES[ply]
 return active~=nil and active.hit[target]==true
end

if SERVER then
 timer.Create("HS2_ActiveAttackVolumes",0.05,0,function()
  local now=CurTime()
  for ply,active in pairs(HS2_ACTIVE_VOLUMES) do
   if GetGlobalInt("HS2_State",0)~=1 or not IsValid(ply) or not ply:Alive() or ply:Team()~=TEAM_HS_KILLER or now>active.untilTime
    or (active.pill~=nil and (not IsValid(active.pill) or HS2_PillOf(ply)~=active.pill)) then
    HS2_ACTIVE_VOLUMES[ply]=nil
   elseif now>=active.startsAt then
    local targets=HS2_VolumeTargets(ply,active.volume)
    for _,v in ipairs(targets) do
     if active.once and active.consumed then break end
     if not active.hit[v] and not active.claimed[v] then
      if isfunction(active.onHit) then
       active.claimed[v]=true
       if active.once then active.consumed=true end
       local ok,err=pcall(active.onHit,v)
       if not ok then ErrorNoHalt("[HS2] active attack: "..tostring(err).."\n") end
      else
       active.hit[v]=true
       local dmg=DamageInfo()
       dmg:SetDamage(active.damage)
       dmg:SetAttacker(ply)
       dmg:SetInflictor(ply)
       dmg:SetDamageType(active.damageType or DMG_CLUB)
       dmg:SetDamagePosition(v:GetPos())
       v:TakeDamageInfo(dmg)
      end
     end
    end
   end
  end
 end)
end

function HS2_SendAttackVolume(ply,volume,hold,damage,damageType,delay,onHit,once)
 if not SERVER or not IsValid(ply) or not istable(volume) or not isvector(volume.origin) then return end
 local sphere=isnumber(volume.radius) and volume.radius>0
 local kind=sphere and 1 or (volume.bodyYaw and 2 or 0)
 local angle=isangle(volume.angle) and volume.angle or Angle()
 local mins=isvector(volume.mins) and volume.mins or Vector()
 local maxs=isvector(volume.maxs) and volume.maxs or Vector()
 if sphere then maxs=Vector(volume.radius,volume.radius,volume.radius) end
 hold=math.Clamp(tonumber(hold) or 1,0.1,5)*HS2_CVN("hs2_attack_hitbox_time",1)
 local eye=ply:EyeAngles()
 local facingYaw=kind==2 and ply:GetAngles().y or eye.y
 local sendBasis=Angle(0,facingYaw,0)
 local delta=volume.origin-ply:GetPos()
 local offset=isvector(volume.offset) and volume.offset or Vector(delta:Dot(sendBasis:Forward()),delta:Dot(sendBasis:Right()),delta.z)
 local yaw=isnumber(volume.yaw) and volume.yaw or facingYaw
 local yawOffset=isnumber(volume.yawOffset) and volume.yawOffset or (kind==2 and 0 or math.AngleDifference(angle.y,eye.y))
 local pitch=isnumber(volume.pitch) and volume.pitch or angle.p
 ply.HS2_LastAttackVolume={kind=kind,origin=volume.origin,angle=angle,offset=offset,yaw=yaw,yawOffset=yawOffset,pitch=pitch,mins=mins,maxs=maxs,targetFilter=volume.targetFilter,untilTime=CurTime()+hold+0.25}
 net.Start("HS2_AttackVolumeFX")
 net.WriteUInt(kind,2)
 net.WriteEntity(ply)
 net.WriteVector(offset)
 net.WriteFloat(yaw)
 net.WriteFloat(yawOffset)
 net.WriteFloat(pitch)
 net.WriteVector(mins)
 net.WriteVector(maxs)
 net.WriteFloat(hold)
 net.Send(ply)
 if SERVER and ((isnumber(damage) and damage>0) or isfunction(onHit)) then
  HS2_ACTIVE_VOLUMES[ply]={volume=ply.HS2_LastAttackVolume,damage=damage,damageType=damageType or DMG_CLUB,startsAt=CurTime()+math.max(0,tonumber(delay) or 0),untilTime=CurTime()+hold,hit={},claimed={},onHit=onHit,once=once==true}
 end
end

function HS2_MeleeTargets(ply)
	local vol = HS2_MeleeVolume(ply)
	local from = ply:WorldSpaceCenter()
	local out = {}
	for _, v in ipairs(player.GetAll()) do
		if v ~= ply and HS2_PillVictimOK and HS2_PillVictimOK(v, ply)
			and HS2_BoxOverlapsTarget(vol.origin,vol.angle,vol.mins,vol.maxs,v) then
			local tr = util.TraceLine({ start = from, endpos = v:WorldSpaceCenter(), mask = MASK_SOLID_BRUSHONLY })
			if not tr.Hit then out[#out + 1] = { p = v, x = v:WorldSpaceCenter():Dot(vol.fwd) } end
		end
	end
	table.sort(out, function(a, b) return a.x < b.x end)
	local list = {}
	for i, e in ipairs(out) do list[i] = e.p end
	return list
end

if SERVER then
	-- телеграф атаки: короткий замах-звук, чтобы выжившие успевали реагировать (честнее для новых игроков)
	local function HS2_KillerTelegraph(ply)
		if IsValid(ply) then ply:EmitSound("weapons/iceaxe/iceaxe_swing1.wav", 65, 100, 0.4) end
	end

	local function HS2_RunMelee(ply, fn)
		local pill=HS2_PillOf(ply)
		local damage=HS2_PillM1Damage and HS2_PillM1Damage() or 30
		local function trigger(target)
			if not IsValid(ply) or not ply:Alive() or not IsValid(pill) or HS2_PillOf(ply)~=pill
				or not HS2_PillVictimOK(target,ply) then return false end
			ply:LagCompensation(true)
			local rawFIS=ents.FindInSphere
			ents.FindInSphere=function() return {target} end
			local previous=pill.HS2_MeleeDispatchTarget
			pill.HS2_MeleeDispatchTarget=target
			local ok,result=pcall(fn,target)
			if IsValid(pill) then pill.HS2_MeleeDispatchTarget=previous end
			ents.FindInSphere=rawFIS
			ply:LagCompensation(false)
			return ok,result
		end
		-- A normal swing can hit only one survivor. Keep the existing
		-- checked volume and native pack attack for the selected target.
		HS2_SendAttackVolume(ply,HS2_MeleeVolume(ply),1,damage,DMG_CLUB,0.05,trigger,true)
		local active=HS2_ACTIVE_VOLUMES[ply]
		if not active then return false end
		active.pill=pill
		ply:LagCompensation(true)
		local box=HS2_VolumeTargets(ply,ply.HS2_LastAttackVolume)
		ply:LagCompensation(false)
		if box[1] then
			active.claimed[box[1]]=true
			active.consumed=true
			return trigger(box[1])
		end
		return true
	end

	local function HS2_PillSphereVolume(origin, radius)
		return { origin = origin, radius = radius }
	end

	local function HS2_PillFrontVolume(ply, range, width, height, yaw)
		yaw = yaw or ply:EyeAngles().y
		return {
			origin = ply:GetPos(),
			angle = Angle(0, yaw, 0),
			mins = Vector(-16, -width * 0.5, -24),
			maxs = Vector(range + 16, width * 0.5, height or 96),
		}
	end

	local function HS2_PuppetYaw(pill, ply)
		local puppet = IsValid(pill) and pill.GetPuppet and pill:GetPuppet()
		return IsValid(puppet) and puppet:GetAngles().y or ply:EyeAngles().y
	end

	local function HS2_BendyGraspVolume(ply, ent, handOrigin, radius)
		local yaw = ply:EyeAngles().y
		local reach = 0
		if IsValid(handOrigin) then
			local delta = handOrigin - ply:GetPos()
			yaw = delta:Angle().y
			reach = delta:Length()
		end
		local width = math.min(tonumber(radius) or 240, HS2_CVN("hs2_bendy_pull_width", 180))
		local height = HS2_CVN("hs2_bendy_pull_height", 120)
		return {
			origin = ply:GetPos(),
			angle = Angle(0, yaw, 0),
			mins = Vector(-16, -width * 0.5, -24),
			maxs = Vector(reach + (tonumber(radius) or 240) + 16, width * 0.5, height),
		}
	end

	function HS2_BendyGraspTargets(ply, ent, handOrigin, radius)
		return HS2_VolumeTargets(ply, HS2_BendyGraspVolume(ply, ent, handOrigin, radius))
	end

	function HS2_RunPillInput(ply, pill, key, fn, event)
		if not IsValid(ply) or not IsValid(pill) or not isfunction(fn) then return fn() end
		if event ~= "PlayerButtonDown" and event ~= "KeyPress" then return fn() end
		if HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(ply, key) then return true end

		local form = pill:GetPillForm()
		local mode, volume, hold, once
		if form == "PIll_redrawnBendy_ah" then
			local puppet = pill:GetPuppet()
			local forward = IsValid(puppet) and puppet:GetForward() or ply:Forward()
			if key == KEY_2 then
				local seq = IsValid(puppet) and puppet:LookupSequence("deploycutout") or -1
				local duration = seq and seq >= 0 and puppet:SequenceDuration(seq) or 1.5
				mode, volume, hold = "timed", HS2_PillFrontVolume(ply, 120, 120, 100, ply:EyeAngles().y), math.max(1.5, duration)
			elseif key == KEY_3 then
				local radius = HS2_CVN("hs2_bendy_pull_range", 240)
				local origin = ply:GetPos() + Vector(0, 0, 20) + forward * 240
				if IsValid(puppet) then
					local hand = puppet:LookupBone("Hand.R")
					local matrix = hand and puppet:GetBoneMatrix(hand)
					if matrix then
						origin = matrix:GetTranslation()
					end
				end
				local seq = IsValid(puppet) and puppet:LookupSequence("grasp2") or -1
				local duration = seq and seq >= 0 and puppet:SequenceDuration(seq) or 2
				mode, volume, hold = "timed", HS2_BendyGraspVolume(ply, pill, origin, radius), math.max(1, duration + 0.05)
			end
		elseif form == "pill_exemod" then
			if key == IN_ATTACK2 then
				mode, volume, hold = "timed", HS2_PillFrontVolume(ply, 90, 90, 96, HS2_PuppetYaw(pill, ply)), 1.7
			elseif key == KEY_R or key == IN_RELOAD then
				mode, volume, hold = "timed", HS2_PillSphereVolume(ply:GetPos() + Vector(0, 0, 8), 64), 1
			end
		elseif form == "pill_EYXmod" then
			if key == IN_ATTACK2 and ply.isInvisible and ply.InvisEYX then return fn() end
			if key == IN_JUMP and event == "KeyPress" then
				mode, volume, hold = "timed", HS2_PillSphereVolume(ply:WorldSpaceCenter(), HS2_CVN("hs2_eyx_leap_radius", 80)), 1.5
			end
		elseif form == "pill_onimod" and (key == KEY_R or key == IN_RELOAD) and pill:GetNWBool("OniShapeshifted") then
			mode, volume, hold, once = "instant", HS2_PillSphereVolume(ply:WorldSpaceCenter(), HS2_CVN("hs2_oni_exit_radius", 150)), 1, true
		end

		if mode == "instant" and form == "pill_onimod" and pill:GetNWBool("OniShapeshifted") then
			HS2_SendAttackVolume(ply, volume, hold)
			local current = pk_pills and pk_pills.getPillTable and pk_pills.getPillTable("pill_onimod")
			if current and isfunction(current.reload) then return current.reload(ply, pill) end
			return fn()
		end

		if mode == "timed" then
			-- Delayed and movement attacks must start without a target; their original scans remain authoritative.
			local result = fn()
			HS2_SendAttackVolume(ply, volume, hold)
			return result
		end
		if mode ~= "instant" then return fn() end

		local function trigger()
			ply:LagCompensation(true)
			local ok, result = pcall(fn)
			ply:LagCompensation(false)
			return ok, result
		end
		HS2_SendAttackVolume(ply, volume, hold, nil, nil, 0.05, trigger, once)
		local active = HS2_ACTIVE_VOLUMES[ply]
		if not active then return true end
		active.pill = pill
		ply:LagCompensation(true)
		local targets = HS2_VolumeTargets(ply, active.volume)
		ply:LagCompensation(false)
		if targets[1] then
			active.claimed[targets[1]] = true
			if once then active.consumed = true end
			return trigger()
		end
		return true
	end

	local function HS2_WrapCostumeKeys()
		local st = scripted_ents.GetStored("pill_ent_costume")
		local ENT = st and st.t
		if not ENT or not isfunction(ENT.DoKeyPress) or ENT.HS2_KeyWrapped then return end
		ENT.HS2_KeyWrapped = true
		local orig = ENT.DoKeyPress

		ENT.DoKeyPress = function(self, ply, key)
			if HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(ply, key) then return end -- стан: способности запрещены
			if key == IN_ATTACK then HS2_KillerTelegraph(ply) end
			local ft = self.formTable
			if key ~= IN_ATTACK or not (ft and ft.attack and ft.attack.mode == "trigger") or not HS2_IsModePill(self) then
				return orig(self, ply, key)
			end
			if self.animFreeze then return orig(self, ply, key) end

			local now = CurTime()
			if (ply.HS2_M1Next or 0) > now then return end -- кд: подсказку рисует клиент
			ply.HS2_M1Next = now + math.max(0, HS2_CVN("hs2_pill_m1_cd", 1.5))
			ply:SetNWFloat("HS2_M1Ready", ply.HS2_M1Next)

			local ok, err = HS2_RunMelee(ply, function() return orig(self, ply, key) end)
			if not ok then ErrorNoHalt("[HS2] pill M1: " .. tostring(err) .. "\n") end
		end
	end
	hook.Add("Initialize", "HS2_WrapCostumeKeys", HS2_WrapCostumeKeys)
	hook.Add("InitPostEntity", "HS2_WrapCostumeKeys", HS2_WrapCostumeKeys)
	timer.Simple(0, HS2_WrapCostumeKeys)

	local function HS2_WrapPhysKeys()
		local st = scripted_ents.GetStored("pill_ent_phys")
		local ENT = st and st.t
		if not ENT or not isfunction(ENT.DoKeyPress) or ENT.HS2_KeyWrapped then return end
		ENT.HS2_KeyWrapped = true
		local orig = ENT.DoKeyPress
		ENT.DoKeyPress = function(self, ply, key)
			if HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(ply, key) then return end -- стан: способности запрещены
			if key == IN_ATTACK then HS2_KillerTelegraph(ply) end
			if key == IN_JUMP and HS2_IsModePill(self) then
				if (ply.HS2_JumpNext or 0) > CurTime() then return end
				local ok, result = pcall(orig, self, ply, key)
				local phys = self:GetPhysicsObject()
				if ok and IsValid(phys) then
					local center = self:WorldSpaceCenter()
					local _, maxs = self:WorldSpaceAABB()
					local ground = util.TraceLine({ start = Vector(center.x, center.y, maxs.z + 2),
						endpos = Vector(center.x, center.y, maxs.z - 8), filter = { ply, self } })
					if ground.Hit then
						local velocity = phys:GetVelocity()
						phys:SetVelocity(Vector(velocity.x, velocity.y, HS2_CVN("hs2_pill_jump_power", 200)))
						ply.HS2_StaminaAirborne = true
						ply.HS2_StaminaAirborneSince = CurTime()
						ply.HS2_JumpNext = CurTime() + HS2_CVN("hs2_move_jump_cooldown", 0.12)
					end
				end
				if not ok then ErrorNoHalt("[HS2] phys pill jump: " .. tostring(result) .. "\n") end
				return result
			end
			local attack = self.formTable and self.formTable.attack
			if key ~= IN_ATTACK or not (attack and attack.mode == "trigger") or not HS2_IsModePill(self) then
				return orig(self, ply, key)
			end
			local now = CurTime()
			if (ply.HS2_M1Next or 0) > now then return end
			ply.HS2_M1Next = now + math.max(0, HS2_CVN("hs2_pill_m1_cd", 1.5))
			ply:SetNWFloat("HS2_M1Ready", ply.HS2_M1Next)
			local ok, err = HS2_RunMelee(ply, function() return orig(self, ply, key) end)
			if not ok then ErrorNoHalt("[HS2] phys pill M1: " .. tostring(err) .. "\n") end
		end
	end
	hook.Add("Initialize", "HS2_WrapPhysKeys", HS2_WrapPhysKeys)
	hook.Add("InitPostEntity", "HS2_WrapPhysKeys", HS2_WrapPhysKeys)
	timer.Simple(0, HS2_WrapPhysKeys)

	--[[ EXE: ускорение от ловушки в погоне не выше hs2_exe_boost_chase_kmh ]]
	function HS2_ExeTrapBoostU(ply, base)
		if HS2.KillerInChase and HS2.KillerInChase(ply) then
			return math.min(base, HS2_KmhToU(HS2_CVN("hs2_exe_boost_chase_kmh", 40)))
		end
		return base
	end

	-- срабатывание ловушки видят и слышат все (эффект рассылается всем клиентам)
	function HS2_ExeTrapFX(trap, victim)
		if not IsValid(trap) then return end
		local pos = trap:GetPos() + Vector(0, 0, 8)
		local fx = EffectData()
		fx:SetOrigin(pos)
		fx:SetScale(1.5)
		fx:SetMagnitude(2)
		fx:SetRadius(48)
		local rf = RecipientFilter()
		rf:AddAllPlayers()
		util.Effect("ThumperDust", fx, true, rf)
		util.Effect("Sparks", fx, true, rf)
		trap:EmitSound("physics/metal/metal_box_impact_hard2.wav", 85, 90)
	end

	--[[ AO ONI: выход из облика — сам Они стоит hs2_oni_exit_root с,
	     выжившие в hs2_oni_exit_radius оглушены hs2_oni_exit_stun с ]]
	function HS2_OniExitStun(ply)
		if not IsValid(ply) then return end
		local now = CurTime()
		ply:SetNWEntity("HS2_OniAs", NULL)
		ply:SetNWString("HS2_OniMimicChar", "")
		ply:SetNWFloat("HS2_RootUntil", now + HS2_CVN("hs2_oni_exit_root", 1))
		ply.HS2_OniKillLock = now + 3.5
		local r = HS2_CVN("hs2_oni_exit_radius", 150)
		local stun = HS2_CVN("hs2_oni_exit_stun", 0.5)
		for _, v in ipairs(player.GetAll()) do
			if v ~= ply and HS2_PillVictimOK and HS2_PillVictimOK(v, ply) and v:GetPos():DistToSqr(ply:GetPos()) <= r * r then
				v:SetNWFloat("HS2_RootUntil", math.max(v:GetNWFloat("HS2_RootUntil", 0), now + stun))
				util.ScreenShake(v:GetPos(), 6, 20, stun, 64)
			end
		end
	end

	--[[ AO ONI: выбор облика — только модели, что сейчас носят живые выжившие ]]
	util.AddNetworkString("HS2_OniPick")

	function HS2_OniOpenPicker(ply, ent)
		local list = {}
		for _, v in ipairs(player.GetAll()) do
			if v ~= ply and HS2_PillVictimOK and HS2_PillVictimOK(v, ply) then
				local m = string.lower(v:GetModel() or "")
				if m ~= "" and #list < 127 then
					list[#list + 1] = v
				end
			end
		end
		if #list == 0 then return false end
		ply.HS2_OniPickOpen = CurTime()
		ply.HS2_OniPickList = list
		ply.HS2_OniPickPill = ent
		net.Start("HS2_OniPick")
		net.WriteUInt(#list, 7)
		for _, v in ipairs(list) do
			net.WriteEntity(v)
			net.WriteString(v:GetModel() or "")
		end
		net.Send(ply)
		return true
	end

	net.Receive("HS2_OniPick", function(_, ply)
		local target = net.ReadEntity()
		if not IsValid(ply) or not ply.HS2_OniPickOpen or CurTime() - ply.HS2_OniPickOpen > 30 then return end
		local allowed = false
		for _, v in ipairs(ply.HS2_OniPickList or {}) do if v == target then allowed = true break end end
		local chosenPill = ply.HS2_OniPickPill
		ply.HS2_OniPickOpen, ply.HS2_OniPickList, ply.HS2_OniPickPill = nil, nil, nil
		if not allowed or not (HS2_PillVictimOK and HS2_PillVictimOK(target, ply)) then return end
		local ent = HS2_PillOf(ply)
		if not IsValid(ent) or ent ~= chosenPill or ent:GetPillForm() ~= "pill_onimod" or ent:GetNWBool("OniShapeshifted") then return end
		if ply.OnHold == true or (ent:GetNWInt("ShapeshiftCooldown", 0) + 15 > CurTime()) then return end
		if isfunction(Shapeshift) then Shapeshift(ply, ent, true, target) end
	end)
end

if CLIENT then
	local mouthCache = {}
	local mouthOpen = setmetatable({}, { __mode = "k" })
	local function MouthControls(puppet, talk)
		local model = puppet:GetModel() or ""
		local cached = mouthCache[model]
		if cached then return cached end
		local controls = { flexes = {} }
		local jawName = istable(talk) and talk.jawbone or nil
		controls.bone = isstring(jawName) and puppet:LookupBone(jawName) or nil
		if not controls.bone then
			for bone = 0, (puppet:GetBoneCount() or 0) - 1 do
				local name = string.lower(puppet:GetBoneName(bone) or "")
				if string.find(name, "jaw", 1, true) or string.find(name, "mandible", 1, true) then
					controls.bone = bone
					break
				end
			end
		end
		local flexCount = puppet.GetFlexNum and puppet:GetFlexNum() or 0
		for flex = 0, flexCount - 1 do
			local name = string.lower(puppet:GetFlexName(flex) or "")
			local mouth = string.find(name, "jawopen", 1, true) or string.find(name, "jaw_open", 1, true)
				or string.find(name, "jawdrop", 1, true) or string.find(name, "jaw_drop", 1, true)
				or string.find(name, "mouthopen", 1, true) or string.find(name, "mouth_open", 1, true)
				or string.find(name, "mouthdrop", 1, true) or string.find(name, "mouth_drop", 1, true)
			if mouth then controls.flexes[#controls.flexes + 1] = flex end
		end
		mouthCache[model] = controls
		return controls
	end

	hook.Add("Think", "HS2_PillMouthSync", function()
		local ft = math.min(FrameTime() * 14, 1)
		for _, speaker in ipairs(player.GetAll()) do
			local role = speaker:Team()
			if speaker:Alive() and (role == TEAM_HS_KILLER or role == TEAM_HS_SURVIVOR) then
				local pill = role == TEAM_HS_KILLER and HS2_PillOf(speaker) or nil
				if IsValid(pill) and pill:GetPillForm() == "PIll_bon_ds_withered" then continue end
				local puppet = IsValid(pill) and pill.GetPuppet and pill:GetPuppet() or speaker
				if IsValid(puppet) then
					local talk = IsValid(pill) and pill.formTable and pill.formTable.talk or nil
					local controls = MouthControls(puppet, talk)
					local target = 0
					if speaker:IsSpeaking() then target = math.Clamp((speaker:VoiceVolume() or 0.5) * 2, 0.15, 1) end
					local amount = Lerp(ft, mouthOpen[puppet] or 0, target)
					mouthOpen[puppet] = amount
					if controls.bone or #controls.flexes > 0 then
						for _, flex in ipairs(controls.flexes) do puppet:SetFlexWeight(flex, amount) end
						if controls.bone and #controls.flexes == 0 then
							puppet:ManipulateBoneAngles(controls.bone, Angle(0, 0, -34 * amount))
						end
					end
				end
			end
		end
	end)

	--[[ ЛКМ: плашка кд в нашем стиле под прицелом ]]
	local flashAt = 0
	hook.Add("KeyPress", "HS2_M1Notice", function(ply, key)
		if key ~= IN_ATTACK or ply ~= LocalPlayer() or not IsFirstTimePredicted() then return end
		if ply:GetNWFloat("HS2_M1Ready", 0) > CurTime() and HS2_IsModePill(HS2_PillOf(ply)) then flashAt = RealTime() end
	end)

	hook.Add("HUDPaint", "HS2_M1Cooldown", function()
		local lp = LocalPlayer()
		if not IsValid(lp) or not lp:Alive() or not HS2_IsModePill(HS2_PillOf(lp)) then return end
		local left = lp:GetNWFloat("HS2_M1Ready", 0) - CurTime()
		if left <= 0 then return end
		local flash = math.Clamp(1 - (RealTime() - flashAt) / 0.6, 0, 1)
		local font = HS2_UI and HS2_UI.fontSmall or "DermaDefault"
		local x, y = ScrW() / 2 + math.sin(RealTime() * 60) * 3 * flash, ScrH() / 2 + 46
		local accent = flash > 0 and Color(220, 60, 60) or Color(245, 200, 80)
		local text = string.format(HS2_TR("ЛКМ: перезарядка %.1f с", "LMB: cooldown %.1f s"), left)
		if HS2_ArtChip then
			HS2_ArtChip(text, font, x, y, 1, 77, accent, 170 + 85 * flash)
		else
			draw.SimpleTextOutlined(text, font, x, y, accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, color_black)
		end
	end)

	--[[ КАМЕРА ПИЛЛОВ: любая камера пака/режима в пилле не заходит в стены.
	     Обёртка ставится на все хуки CalcView (паки снимают чужие хуки, обёртка едет вместе с их функцией) ]]
	-- таблица обёрток и исходный hook.Add — глобальные: переживают автообновление файла
	-- (иначе после каждого сохранения камера пиллов оборачивалась ещё раз поверх старой обёртки)
	HS2_CalcViewWrapped = HS2_CalcViewWrapped or setmetatable({}, { __mode = "k" })
	local wrapped = HS2_CalcViewWrapped
	local camFrac = 1

	local function CamFilter(e)
		if e:IsPlayer() or e:IsNPC() then return false end
		local c = e:GetClass()
		if c == "pill_puppet" or c == "pill_ent_costume" or c == "pill_ent_phys" then return false end
		return true
	end

	local function HS2_FixPillView(ply, view)
		if not istable(view) or not isvector(view.origin) then return view end
		if not HS2_CVN or HS2_CVN("hs2_pill_cam_collide", 1) == 0 then return view end
		local ent = HS2_PillOf(ply)
		if not IsValid(ent) or (ent.formTable and ent.formTable.type == "phys") then return view end
		if ply:GetViewEntity() ~= ply then return view end

		local eye = ply:EyePos()
		if view.origin:DistToSqr(eye) > 450 * 450 then return view end -- катсцены/скримеры паков не трогаем
		local pillThirdPerson = GetConVar("pk_pill_cl_thirdperson")
		if ply:Team() == TEAM_HS_KILLER and (not pillThirdPerson or not pillThirdPerson:GetBool()) then
			view.fov = math.min((view.fov or ply:GetFOV()) + 4, 86)
		end
		if ent:GetPillForm() == "PIll_bon_ds_withered" and view.origin:DistToSqr(eye) > 40 * 40 then
			local offset = view.origin - eye
			view.origin = eye + offset * 1.15
		end

		-- опора камеры: от центра тела к глазам, не дальше стены/потолка
		local center = ply:WorldSpaceCenter()
		local t1 = util.TraceLine({ start = center, endpos = eye, filter = CamFilter, mask = MASK_SOLID })
		local pivot = t1.Hit and (t1.HitPos + (center - t1.HitPos):GetNormalized() * 6) or eye

		-- 3-е лицо пилла: камера через плечо (hs2_tp_pill_side / смена плеча — hs2_emotes.lua)
		if HS2_TPPillOffset and view.origin:DistToSqr(eye) > 40 * 40 then
			view.origin = HS2_TPPillOffset(view, ply)
		end

		local want = view.origin - pivot
		local len = want:Length()
		if len < 1 then return view end
		local h = Vector(8, 8, 8)
		local t2 = util.TraceHull({ start = pivot, endpos = view.origin, mins = -h, maxs = h, filter = CamFilter, mask = MASK_SOLID })
		if t2.StartSolid then
			t2 = util.TraceLine({ start = pivot, endpos = view.origin, filter = CamFilter, mask = MASK_SOLID })
		end
		local frac = math.Clamp(t2.Fraction, 0, 1)
		-- к стене — сразу, обратно — плавно
		if frac < camFrac then camFrac = frac else camFrac = Lerp(math.Clamp(FrameTime() * 6, 0, 1), camFrac, frac) end
		view.origin = pivot + want * camFrac
		return view
	end

	hook.Add("EntityEmitSound", "HS2_KillerPillFirstPersonSound", function(data)
		local source = data.Entity
		local owner = IsValid(source) and (source:IsPlayer() and source or HS2_KitKillerOf and HS2_KitKillerOf(source)) or nil
		local name = string.lower(data.SoundName or data.OriginalSoundName or "")
		local footstep = name:find("footstep", 1, true) or name:find("bon_walkstep", 1, true)
			or name:find("bon_runstep", 1, true) or name:find("gentoi/witheredbon/", 1, true) or name:find("circlestep", 1, true)
			or name:find("ds.oni", 1, true) or name:find("oni/footsteps/", 1, true)
			or name:find("redrawn/bendy/redrawn_step", 1, true)
			or name:find("locust_body_step", 1, true) or name:find("ignitedones/step_", 1, true)
			or name:find("nexus/indoraptor/", 1, true) or name:find("redimated/herobrine/step", 1, true)
			or name:find("dark/eyxnew/footsteps/", 1, true) or name:find("dark/exe/footsteps/", 1, true)
			or name:find("slender/aka_manto/footstep/", 1, true) or name:find("halloween/footsteps", 1, true)
		if footstep and owner and HS2_CrouchSilent(owner) then return true end
		local listener = LocalPlayer()
		if not IsValid(listener) or listener:Team() ~= TEAM_HS_KILLER or not listener:Alive() then return end
		local third = GetConVar("pk_pill_cl_thirdperson")
		if third and third:GetBool() then return end
		if owner ~= listener then return end
		if footstep then data.Volume = (data.Volume or 1) * 0.25 end
	end)

	local function Wrap(fn)
		if wrapped[fn] then return fn end
		local w = function(ply, ...)
			local a, b, c = fn(ply, ...)
			if istable(a) then
				a = HS2_FixPillView(ply, a)
				local pill = HS2_PillOf(ply)
				if ply == LocalPlayer() and ply:Team() == TEAM_HS_KILLER and HS2_IsModePill(pill)
					and isvector(a.origin) and a.origin:DistToSqr(ply:EyePos()) <= 80 * 80 then
					a = HS2_ApplyCameraMotion(ply, a)
				end
			end
			return a, b, c
		end
		wrapped[w] = true
		return w
	end

	HS2_CalcViewRawAdd = HS2_CalcViewRawAdd or hook.Add
	local rawAdd = HS2_CalcViewRawAdd
	function hook.Add(ev, id, fn, ...)
		if ev == "CalcView" and isfunction(fn) and id ~= "HS2_FXZoom" then fn = Wrap(fn) end
		return rawAdd(ev, id, fn, ...)
	end

	local function WrapExisting()
		for id, fn in pairs(table.Copy(hook.GetTable().CalcView or {})) do
			if isfunction(fn) and not wrapped[fn] and id ~= "HS2_FXZoom" then rawAdd("CalcView", id, Wrap(fn)) end
		end
	end
	WrapExisting()
	rawAdd("InitPostEntity", "HS2_WrapCalcView", WrapExisting)

	--[[ ПОДСВЕТКА ДЛЯ ВСЕХ: пойманный ловушкой EXE (красным) и кляксой Бенди (чернилами) ]]
	rawAdd("PreDrawHalos", "HS2_MarkHalos", function()
		local trap, ink, revealed = {}, {}, {}
		local now = CurTime()
		for _, p in ipairs(player.GetAll()) do
			if p ~= LocalPlayer() and p:Alive() and p:GetObserverMode() == OBS_MODE_NONE then
				if p:GetNWBool("EXETrap") then trap[#trap + 1] = p
				elseif p:GetNWFloat("HS2_MarkUntil", 0) > now then ink[#ink + 1] = p end
				if p:Team() == TEAM_HS_KILLER and p:GetNWFloat("HS2_NGExposedUntil", 0) > now then
					revealed[#revealed + 1] = p
					local pill = HS2_PillOf(p)
					if IsValid(pill) then
						revealed[#revealed + 1] = pill
						if pill.GetPuppet then
							local puppet = pill:GetPuppet()
							if IsValid(puppet) and puppet ~= pill then revealed[#revealed + 1] = puppet end
						end
					end
				end
			end
		end
		if #trap > 0 then if HS2_AuraHalo then HS2_AuraHalo(trap, Color(255, 24, 24), 4, 4, 4, true, true) else HS2_LocalOptimizedHalo(trap, Color(255, 24, 24), 4, 4, 4, true, true) end end
		if #ink > 0 then if HS2_AuraHalo then HS2_AuraHalo(ink, Color(160, 70, 255), 4, 4, 4, true, true) else HS2_LocalOptimizedHalo(ink, Color(160, 70, 255), 4, 4, 4, true, true) end end
		if #revealed > 0 then if HS2_AuraHalo then HS2_AuraHalo(revealed, Color(255, 65, 45), 5, 5, 2, true, true) else halo.Add(revealed, Color(255, 65, 45), 5, 5, 2, true, true) end end
	end)

	--[[ НИК ПРИ НАВОДКЕ: в нашем стиле; выжившие зелёным; Они в облике — живой ник того,
	     чью модель носит (тоже зелёным) ]]
	local GREEN = Color(40, 150, 60)
	local RED = Color(176, 40, 58)

	local function OwnerOf(e)
		if not IsValid(e) then return nil end
		if e:IsPlayer() then return e end
		local p = e.GetPillUser and e:GetPillUser()
		if IsValid(p) then return p end
		local par = e:GetParent()
		if IsValid(par) and par.GetPillUser then p = par:GetPillUser() if IsValid(p) then return p end end
		if IsValid(par) and par:IsPlayer() then return par end
	end

	function GM:HUDDrawTargetID()
		local lp = LocalPlayer()
		if not IsValid(lp) then return end
		if GetGlobalInt("HS2_State", 0) == HS2.State.ACTIVE then return end
		if HS2_IsSpectatorCl and HS2_IsSpectatorCl(lp) then return end
		local mine = HS2_PillOf(lp)
		local start = lp:EyePos()
		local tr = util.TraceLine({
			start = start, endpos = start + lp:GetAimVector() * 1400, mask = MASK_SHOT,
			filter = function(e)
				if e == lp or e == mine then return false end
				if IsValid(mine) and mine.GetPuppet and e == mine:GetPuppet() then return false end
				return true
			end
		})
		local p = OwnerOf(tr.Entity)
		if not IsValid(p) or p == lp or not p:Alive() or p:GetObserverMode() ~= OBS_MODE_NONE then return end

		local name, col
		local pill = HS2_PillOf(p)
		if IsValid(pill) and pill:GetNWBool("OniShapeshifted") then
			name, col = HS2_GetDisplayName and HS2_GetDisplayName(p) or p:Nick(), GREEN
		elseif p:Team() == TEAM_HS_SURVIVOR then
			name, col = p:Nick(), GREEN
		elseif p:Team() == TEAM_HS_KILLER then
			if IsValid(pill) and pill.GetPuppet and IsValid(pill:GetPuppet()) and pill:GetPuppet():GetRenderMode() == RENDERMODE_NONE then return end
			name, col = p:Nick(), RED
		else
			name, col = p:Nick(), team.GetColor(p:Team())
		end

		local font = HS2_UI and HS2_UI.fontSmall or "DermaDefault"
		surface.SetFont(font)
		local tw, th = surface.GetTextSize(name)
		local w, h = tw + 26, th + 8
		local x, y = ScrW() / 2 - w / 2, ScrH() / 2 + 18
		if HS2_ArtPlate then HS2_ArtPlate(x, y, w, h, 230, 61) end
		draw.SimpleText(name, font, ScrW() / 2, y + h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	hook.Add("HUDDrawTargetID", "HS2_SpectatorTargetIDBlock", function()
		local ply = LocalPlayer()
		if GetGlobalInt("HS2_State", 0) == HS2.State.ACTIVE then return true end
		if HS2_IsSpectatorCl and HS2_IsSpectatorCl(ply) then return true end
	end)

	local overheadLOS = setmetatable({}, { __mode = "k" })
	local overheadText = setmetatable({}, { __mode = "k" })
	local overheadAlpha = setmetatable({}, { __mode = "k" })
	hook.Add("HUDPaint", "HS2_OverheadLabels", function()
		local lp = LocalPlayer()
		if not IsValid(lp) or not lp:Alive() or GetGlobalInt("HS2_State", 0) ~= HS2.State.ACTIVE then return end
		if HS2_IsSpectatorCl and HS2_IsSpectatorCl(lp) then return end
		local myTeam = lp:Team()
		if myTeam ~= TEAM_HS_SURVIVOR and myTeam ~= TEAM_HS_KILLER then return end

		local eye = lp:EyePos()
		local aim = lp:GetAimVector()
		local font = HS2_UI and HS2_UI.fontSmall or "DermaDefault"
		local scrW, scrH = ScrW(), ScrH()
		local now = RealTime()
		local blend = 1 - math.exp(-FrameTime() * 14)

		for _, p in ipairs(player.GetAll()) do
			if p ~= lp and p:Alive() and p:Team() == myTeam and p:GetObserverMode() == OBS_MODE_NONE then
				local pill = HS2_PillOf(p)
				local target = IsValid(pill) and pill or p
				local basePos = target:GetPos()
				local _, maxs = target:WorldSpaceAABB()
				local pos = Vector(basePos.x, basePos.y, maxs.z + 8)
				local distSq = eye:DistToSqr(pos)
				local fade = math.Clamp((500 - math.sqrt(distSq)) / 50, 0, 1)
				local targetAlpha = fade * fade * (3 - 2 * fade)
				local state = overheadAlpha[p]
				if not state then state = { a = 0 } overheadAlpha[p] = state end
				state.a = Lerp(state.a, targetAlpha, blend)
				if state.a <= 0.01 then continue end

				local screen = pos:ToScreen()
				if screen.visible and screen.x > 20 and screen.x < scrW - 20 and screen.y > 20 and screen.y < scrH - 20 then
					local cached = overheadLOS[p]
					if not cached or now >= cached.expires or cached.eye:DistToSqr(eye) > 256 or cached.pos:DistToSqr(pos) > 256 then
						local tr = util.TraceLine({
							start = eye,
							endpos = pos,
							mask = MASK_SHOT,
							filter = function(e)
								if e == lp or e == pill then return false end
								if IsValid(pill) and pill.GetPuppet and e == pill:GetPuppet() then return false end
								return true
							end
						})
						cached = {
							expires = now + 0.1,
							eye = eye,
							pos = pos,
							visible = not tr.Hit or tr.Entity == p or tr.Entity == pill
								or (IsValid(pill) and pill.GetPuppet and tr.Entity == pill:GetPuppet())
						}
						overheadLOS[p] = cached
					end
					if cached.visible then
						local alpha = state.a
						local name = HS2_GetDisplayName and HS2_GetDisplayName(p) or p:Nick()
						local metrics = overheadText[p]
						if not metrics or metrics.name ~= name then
							surface.SetFont(font)
							local tw, th = surface.GetTextSize(name)
							metrics = { name = name, tw = tw, th = th }
							overheadText[p] = metrics
						end
						local tw, th = metrics.tw, metrics.th
						local x, y = screen.x - tw / 2 - 10, screen.y - th - 8
						local accent = myTeam == TEAM_HS_SURVIVOR and HS2_PASTEL.mint or HS2_PASTEL.pink
						if isfunction(HS2_PastelPlate) then
							HS2_PastelPlate(x, y, tw + 20, th + 8, HS2_PASTEL.paper, 238 * alpha, 800 + p:EntIndex())
						else
							draw.RoundedBox(4, x, y, tw + 20, th + 8, Color(22, 18, 30, 220 * alpha))
						end
						surface.SetDrawColor(accent.r, accent.g, accent.b, 250 * alpha)
						surface.DrawRect(x, y, 3, th + 8)
						local ink = HS2_PASTEL.ink
						draw.SimpleText(name, font, screen.x, y + (th + 8) * 0.5, Color(ink.r, ink.g, ink.b, 255 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

						local targetEye = IsValid(pill) and pill:GetPos() + Vector(0, 0, 40) or p:EyePos()
						local toTarget = (targetEye - eye):GetNormalized()
						local toLocal = (eye - targetEye):GetNormalized()
						if aim:Dot(toTarget) > 0.94 and p:GetAimVector():Dot(toLocal) > 0.94 then
							local hp, maxHp
							if HS2_GetDisplayHealth then
								hp, maxHp = HS2_GetDisplayHealth(p)
							else
								hp, maxHp = p:Health(), p:GetMaxHealth()
							end
							local hpText = math.floor(hp) .. " / " .. math.floor(maxHp)
							if metrics.hpText ~= hpText then
								surface.SetFont(font)
								metrics.hw = surface.GetTextSize(hpText)
								metrics.hpText = hpText
							end
							local hw = metrics.hw
							local hy = y - th - 10
							if isfunction(HS2_PastelPlate) then
								HS2_PastelPlate(screen.x - hw / 2 - 9, hy, hw + 18, th + 6, HS2_PASTEL.butter, 238 * alpha, 900 + p:EntIndex())
							else
								draw.RoundedBox(4, screen.x - hw / 2 - 9, hy, hw + 18, th + 6, Color(22, 18, 30, 220 * alpha))
							end
							draw.SimpleText(hpText, font, screen.x, hy + (th + 6) * 0.5, Color(ink.r, ink.g, ink.b, 255 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						end
					end
				end
			end
		end
	end)

--[[ AO ONI: окно выбора облика ]]
	net.Receive("HS2_OniPick", function()
		local n = net.ReadUInt(7)
		local list = {}
		for i = 1, n do list[i] = { p = net.ReadEntity(), model = net.ReadString() } end
		if IsValid(HS2_OniPickFrame) then HS2_OniPickFrame:Remove() end

		local cell, pad = 120, 14
		local cols = math.min(n, 5)
		local rows = math.ceil(n / 5)
		local w = math.max(360, cols * (cell + pad) + pad + 40)
		local h = math.min(96 + rows * (cell + 30 + pad) + 20, math.max(200, ScrH() - 80))

		local frame = vgui.Create("DFrame")
		HS2_OniPickFrame = frame
		frame:SetSize(w, h)
		frame:Center()
		frame:SetTitle("")
		frame:SetDraggable(false)
		frame:MakePopup()
		frame:SetKeyboardInputEnabled(false)
		if HS2_StyleTaskFrame then HS2_StyleTaskFrame(frame) end
		frame.OnClose = function() gui.EnableScreenClicker(false) end
		local born = RealTime()
		frame.Think = function(self) if RealTime() - born > 20 or not LocalPlayer():Alive() then self:Close() end end

		local title = vgui.Create("DLabel", frame)
		title:SetFont(HS2_UI and HS2_UI.fontSmall or "DermaDefault")
		title:SetText(HS2_TR("Чей облик принять?", "Whose form to take?"))
		title:SetTextColor(Color(196, 233, 242))
		title:SetPos(32, 20)
		title:SizeToContents()

		local scroll = vgui.Create("DScrollPanel", frame)
		scroll:SetPos(10, 64)
		scroll:SetSize(w - 20, h - 74)
		local x0 = math.max(4, (w - 40 - (cols * (cell + pad) - pad)) / 2)
		for i, e in ipairs(list) do
			local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
			local bx, by = x0 + col * (cell + pad), row * (cell + 30 + pad)
			local btn = scroll:Add("DButton")
			btn:SetPos(bx, by)
			btn:SetSize(cell, cell + 30)
			btn:SetText("")
			btn.Paint = function(b, bw, bh)
				if HS2_ArtPlate then HS2_ArtPlate(4, 4, bw - 12, bh - 12, 255, 500 + i, b:IsHovered() and HS2_ART.navyHi or HS2_ART.navy2) end
				local nm = IsValid(e.p) and e.p:Nick() or "?"
				draw.SimpleText(nm, HS2_UI and HS2_UI.fontSmall or "DermaDefault", bw / 2, bh - 18, Color(196, 233, 242), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			local icon = vgui.Create("SpawnIcon", btn)
			icon:SetModel(e.model)
			icon:SetPos(14, 10)
			icon:SetSize(cell - 28, cell - 28)
			icon:SetMouseInputEnabled(false)
			btn.DoClick = function()
				net.Start("HS2_OniPick")
				net.WriteEntity(e.p)
				net.SendToServer()
				frame:Close()
			end
		end
	end)
end

--[[ ПЕРЕВЫДАЧА ПИЛЛА HS2: кд способностей не сбрасываются.
     NW-записи кд пилла дублируются на игрока и восстанавливаются на новом костюме. ]]
if SERVER then
	local CD_PAT = "cooldown|_cd|cd_|ready|next|until|charge|timeleft"
	local function isPill(e)
		local c = e:GetClass()
		return c == "pill_ent_costume" or c == "pill_ent_phys"
	end
	local function pillOwner(e)
		local p = e.GetPillUser and e:GetPillUser() or nil
		if not IsValid(p) then p = e:GetOwner() end
		return IsValid(p) and p:IsPlayer() and p or nil
	end
	local meta = FindMetaTable("Entity")
	for _, name in ipairs({ "SetNWInt", "SetNWFloat", "SetNWBool" }) do
		local orig = meta[name]
		meta[name] = function(self, key, val, ...)
			if isPill(self) and isstring(key) and string.find(string.lower(key), CD_PAT) then
				local p = pillOwner(self)
				if p then
					p.HS2_CDStore = p.HS2_CDStore or {}
					p.HS2_CDStoreRound = HS2.RoundStartTime
					p.HS2_CDStore[name .. ":" .. key] = val
				end
			end
			return orig(self, key, val, ...)
		end
	end
	hook.Add("PlayerDeath", "HS2_CDStoreClear", function(ply) ply.HS2_CDStore = nil ply.HS2_CDStoreRound = nil end)
	hook.Add("HS2_RoundEnd", "HS2_CDStoreRoundClear", function()
		for _, p in ipairs(player.GetAll()) do p.HS2_CDStore = nil p.HS2_CDStoreRound = nil end
	end)
end

function HS2_RestorePillCDs(ply, ent)
	if not SERVER or not IsValid(ent) or not ply.HS2_CDStore then return end
	if ply.HS2_CDStoreRound ~= HS2.RoundStartTime then ply.HS2_CDStore = nil ply.HS2_CDStoreRound = nil return end
	for k, v in pairs(ply.HS2_CDStore) do
		local meth, key = string.match(k, "^(SetNW%a+):(.+)$")
		if meth and key and isfunction(ent[meth]) then
			pcall(ent[meth], ent, key, v)
		end
	end
end
