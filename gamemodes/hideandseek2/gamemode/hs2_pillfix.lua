--[[ ===== HS2 PILL FIX: пиллы трогают ТОЛЬКО живых выживших в раунде =====
     Работает поверх любого установленного Pill Pack, саму аддон-папку/воркшоп НЕ правим.
     Что было не так (найдено в исходниках):
       * akamanto.lua (Aka Manto): удар искал в радиусе ЛЮБОГО игрока не из TEAM_SPECTATOR,
         а также NPC/NextBot — наблюдатели hs2 (Spectate, формально живые, камера у цели) убивались,
         NPC/некстботам навсегда замораживался Think. entity:SetActiveWeapon(nil) кидал ошибку
         посреди скримера -> жертва оставалась замороженной.
       * сам режим (init.lua, HS2_DoorBust): пилл-киллер на бегу выбивал двери, а всё с
         поверхностью "default" (большинство пропов) получало урон как «стекло» и ломалось.
     Что делает этот файл:
       1) подменяет атаку pill_pakamanto в таблице формы Pill Pack (pk_pills.getPillTable) на
          безопасную — неважно, какая версия akamanto.lua лежит на сервере;
       2) любой урон от пилла/куклы пилла по НЕ-игрокам (двери, пропы, NPC) блокируется
          (hs2_pill_door_bust 1 возвращает выбивание дверей пиллами);
       3) урон пиллов по игрокам проходит только по живым выжившим в раунде;
       4) Player:Kill() в активном раунде не убивает наблюдателей (Kill обходит хуки урона);
          хук HS2_PreKill (true = отменить) — для наборов персонажей (hs2_charkit.lua);
       5) WH Sonic.EXE по таймеру (подсветка Pumpkin Rabbit по ПКМ рисуется в cl_init.lua).
       6) r19: Withered Bon — анимация переноски тела (Space). Пак ставит анимацию «holding» слоем на
          серверной кукле, но у куклы типа anim слои клиентам не передаются, поэтому руки не двигались.
          Клиент сам проигрывает ту же «holding» (из модели пака) на скрытой копии и переносит позу
          рук на куклу (BuildBonePositions), плавно, как в паке (Lerp ×8). Сама механика Space — родная. ]]

HS2 = HS2 or {}

-- можно ли пиллу убить/задеть игрока v (killer — игрок в пилле)
function HS2_PillVictimOK(v, killer)
	if not IsValid(v) or not v:IsPlayer() or v == killer then return false end
	if not v:Alive() or v:GetObserverMode() ~= OBS_MODE_NONE then return false end
	if (v.HS2_KitGodUntil or 0) > CurTime() or (v.HS2_RunnerShoveProtectUntil or 0) > CurTime() then return false end
	if HS2_IsAFK and HS2_IsAFK(v) then return false end
	if SERVER and HS2_ActiveVolumeWasHit and HS2_ActiveVolumeWasHit(killer,v) then return false end
	if GetGlobalInt("HS2_State", 0) ~= 1 then return false end
	return v:Team() == TEAM_HS_SURVIVOR
end

-- WH eligibility is independent of temporary damage immunity and stun.
function HS2_WH_IsRoundPlayer(ply, role)
	if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() or ply.HS2_Dead
		or ply:GetObserverMode() ~= OBS_MODE_NONE or ply:GetNWBool("HS2_AngelLimbo", false)
		or ply:GetNWBool("HS2_AFK", false) then return false end
	local current = ply:Team()
	return (current == TEAM_HS_SURVIVOR or current == TEAM_HS_KILLER) and (role == nil or current == role)
end

function HS2_WH_IsLiveSurvivor(ply)
	return HS2_WH_IsRoundPlayer(ply, TEAM_HS_SURVIVOR)
end

function HS2_WH_RoundActive()
	return GetGlobalInt("HS2_State", 0) == HS2.State.ACTIVE
end

local function HS2_AbilityObstacle(ent)
	if ent:IsPlayer() or ent.HS2_TrapMine then return false end
	local class = ent:GetClass()
	return class ~= "pill_ent_phys" and class ~= "pill_ent_costume" and class ~= "pill_puppet" and class ~= "pill_attachment"
end

function HS2_AbilityClearLine(origin, target)
	local trace = util.TraceLine({ start = origin, endpos = target, filter = HS2_AbilityObstacle, mask = MASK_SOLID })
	return not trace.StartSolid and not trace.Hit
end

function HS2_WH_NoseyActive(ply, pill, now)
	return HS2_WH_RoundActive() and HS2_WH_IsRoundPlayer(ply, TEAM_HS_KILLER)
		and IsValid(pill) and pill:GetPillForm() == "pill_gentoi_nosey"
		and pill:GetNWFloat("HS2_NoseyWHUntil", 0) > now
end

-- Snapshot IDs survive a target being outside the viewer's PVS. The life
-- counter prevents an old activation from highlighting a respawned target.
function HS2_WH_SnapshotMatches(snapshot, target)
	return snapshot and snapshot[target:UserID()] == target:GetNWInt("HS2_WHLife", 0)
end

if SERVER then
	function HS2_WH_WriteSnapshot(list)
		local snapshot = {}
		net.WriteUInt(#list, 8)
		for _, target in ipairs(list) do
			local id, life = target:UserID(), target:GetNWInt("HS2_WHLife", 0)
			net.WriteUInt(id, 16)
			net.WriteUInt(life, 16)
			snapshot[id] = life
		end
		return snapshot
	end
else
	function HS2_WH_ReadSnapshot()
		local snapshot = {}
		for i = 1, net.ReadUInt(8) do
			local id = net.ReadUInt(16)
			snapshot[id] = net.ReadUInt(16)
		end
		return snapshot
	end
end

local whRed = Color(255, 24, 24)
local whWhite = Color(255, 255, 255)
local whInk = Color(160, 70, 255)
local whThermal = Color(155, 0, 155)
local whRoar = Color(255, 200, 50)
local whAka = Color(255, 60, 60)
local whBon = Color(3, 252, 248)
local whTrap = Color(255, 150, 40)

-- SetupPlayerVisibility runs for each recipient of the same server snapshot.
-- Only these four public marks can reveal anyone to a non-killer. Never cache
-- eligibility, colours, a viewer's private targets, or the result of a reveal.
local noForm = {}
local markTick, markedSurvivors, markedKillers
local function PublicCandidates(now)
	local tick = engine.TickCount()
	if markTick ~= tick then
		markedSurvivors, markedKillers = {}, {}
		for _, p in player.Iterator() do
			local role = p:Team()
			if role == TEAM_HS_SURVIVOR then
				if p:GetNWBool("EXETrap", false) or p:GetNWFloat("HS2_MarkUntil", 0) > now then
					markedSurvivors[#markedSurvivors + 1] = p
				end
			elseif role == TEAM_HS_KILLER then
				if p:GetNWFloat("HS2_NGExposedUntil", 0) > now or p:GetNWFloat("HS2_TrapRevealUntil", 0) > now then
					markedKillers[#markedKillers + 1] = p
				end
			end
		end
		markTick = tick
	end
	return markedSurvivors, markedKillers
end

-- Each pack keeps its trigger and native range. The same choice of player
-- targets drives client highlights and server visibility for the viewer.
function HS2_WH_Collect(viewer, now, reveal, visibilityPass)
	if not HS2_WH_RoundActive() or not IsValid(viewer) then return end
	local killer = HS2_WH_IsRoundPlayer(viewer, TEAM_HS_KILLER)
	local survivor = HS2_WH_IsLiveSurvivor(viewer)
	local pill = killer and HS2.GetPillEnt(viewer)
	local ft = IsValid(pill) and pill.formTable or noForm
	local form = IsValid(pill) and pill:GetPillForm()
	local direct
	if (killer and HS2_WH_NoseyActive(viewer, pill, now)) or (form and viewer:GetNWBool("PRwallhaks", false)) then
		direct = whRed
	elseif form == "rpp_herobrine" and pill:GetNWFloat("_rpp_SpectralSightcd", 0) > now then
		direct = whWhite
	elseif (form == "PIll_rachel_ah" and pill:GetNWInt("Rwallhaks", 0) > now)
		or (form == "pill_indo" and pill:GetNWInt("Swallhaks", 0) > now) then
		direct = whThermal
	end
	local akaPos = form == "pill_pakamanto" and viewer:GetNWBool("AkaManto_SilentMode", false) and viewer:GetPos()
	-- The roar keeps its native radius. Use the activation snapshot so moving
	-- toward another player during the effect cannot add a new target.
	local roar = form == "pill_indo" and pill:GetNWFloat("HS2_IndoRoarWHUntil", 0) > now
	local roarTargets = roar and pill.HS2_IndoRoarTargets
	local survivors, killers
	if SERVER and visibilityPass and not killer then
		survivors, killers = PublicCandidates(now)
	else
		survivors, killers = team.GetPlayers(TEAM_HS_SURVIVOR), team.GetPlayers(TEAM_HS_KILLER)
	end
	for _, target in ipairs(survivors) do
		if target ~= viewer and HS2_WH_IsLiveSurvivor(target) then
			if target:GetNWBool("EXETrap", false) then
				reveal(target, whRed)
			elseif target:GetNWFloat("HS2_MarkUntil", 0) > now then
				reveal(target, whInk)
			elseif direct and (direct ~= whThermal or target:GetColor().a > 30) then
				reveal(target, direct)
			elseif HS2_WH_SnapshotMatches(roarTargets, target) then
				reveal(target, whRoar)
			elseif akaPos and target:GetPos():DistToSqr(akaPos) <= 500 ^ 2 then
				reveal(target, whAka)
			elseif (ft.exe_initialize and target:GetNWFloat("HS2_WH_EXE", 0) > now)
				or (ft.pr_initialize and target:GetNWBool("PRwallhaksmod", false))
				or (ft.HandleAnimEvent_g_aooni and target:GetNWFloat("HS2_WH_ONI", 0) > now)
				or ((ft._bon_pill_ds or ft._bon_pill_ds_withered) and target:GetNWFloat("HS2_WH_BON", 0) > now)
				or (ft.eyx_initialize and target:GetNWBool("EYXjumpscare", false))
				or ((ft.vitamimic_initialize or ft.eldermimic_initialize) and target:GetNWBool("vitaHL", false)) then
				reveal(target, whRed)
			elseif (ft._locust_pill_ds == "IT'S THE AMAZING LOCUST" and target:GetNWInt("OutlineEntity_locust_gen", 0) > now)
				or (form == "rpp_herobrine" and target:GetNWFloat("_rpp_hallucinationhighlight", 0) > now)
				or (form == "PIll_bon_ds_withered" and (target:GetNW2Float("outline_witheredbon_gentoi", 0) > now
					or target:GetNW2Float("outline_witheredbon_gentoi_distance", 0) > now)) then
				reveal(target, whWhite)
			elseif ft.think_n_bon and target:GetNWBool("bonHL", false) then
				reveal(target, whBon)
			end
		end
	end

	for _, target in ipairs(killers) do
		if HS2_WH_IsRoundPlayer(target, TEAM_HS_KILLER) then
			if (survivor or (killer and target == viewer)) and target:GetNWFloat("HS2_NGExposedUntil", 0) > now then
				reveal(target, whWhite, target == viewer)
			elseif target ~= viewer and target:GetNWFloat("HS2_TrapRevealUntil", 0) > now then
				reveal(target, whTrap)
			end
		end
	end
end

-- Цели атак пиллов: пропускаем всех, кроме живых выживших. Мёртвые наблюдатели в OBS_MODE_CHASE
-- стоят прямо в убийце/жертве, а циклы паков делают break на первом найденном игроке, поэтому
-- в конце LMS (много наблюдателей) Ao Oni/EYX и др. «хватали» наблюдателя и не убивали. NPC/некстботов
-- тоже пропускаем: урон пиллов по ним всё равно заблокирован (HS2_PillFixDamage).
function HS2_PillSkipTarget(v, killer)
	if not IsValid(v) then return true end
	if not v:IsPlayer() then return v:IsNPC() or v:IsNextBot() end
	return not HS2_PillVictimOK(v, killer)
end

if CLIENT then
	-- Cover the original hook when Aka Manto is installed as a Workshop add-on.
	hook.Add("InitPostEntity", "HS2_PillFixHalo", function()
		hook.Remove("PreDrawHalos", "AkaManto_SilentPlayerHighlight")
	end)
end

-- Shared rule for native M1 finishers: apply a real, ordinary damage
-- event before any grab/camera/freeze/teleport, or permit the original
-- lethal sequence without subtracting HP a second time.
function HS2_PillM1Damage()
	local cv=GetConVar("hs2_pill_m1_damage")
	return math.Clamp(cv and cv:GetInt() or 30,1,200)
end

function HS2_PillFinisherGate(ply,ent,v,duration)
	if not SERVER then return false end
	if not IsValid(ply) or not ply:Alive() or ply:Team()~=TEAM_HS_KILLER or not IsValid(ent)
		or not HS2_PillVictimOK(v,ply) then return false end
	local lock=v.HS2_PillFinishLock
	if lock and IsValid(lock.pill) and lock.untilTime>CurTime() then return false end
	local damage=HS2_PillM1Damage()
	if v:Health()>damage then
		local before=v:Health()
		local dmg=DamageInfo()
		dmg:SetDamage(damage)
		dmg:SetAttacker(ply)
		dmg:SetInflictor(ply)
		dmg:SetDamageType(DMG_CLUB)
		dmg:SetDamagePosition(v:WorldSpaceCenter())
		v:TakeDamageInfo(dmg)
		-- Mark AFTER TakeDamageInfo: HS2_PillVictimOK is also called by
		-- EntityTakeDamage, so marking before it would cancel our own hit.
		if HS2_MarkActiveVolumeHit then HS2_MarkActiveVolumeHit(ply,v) end
		if IsValid(v) and v:Health()<before then
			v:EmitSound("physics/body/body_medium_impact_hard1.wav",65,100,0.65)
		end
		return false
	end
	-- Keep the victim alive until the pack's own final animation event.
	-- Prevent two killers from starting simultaneous M1 executions on it.
	v.HS2_PillFinishLock={pill=ent,killer=ply,untilTime=CurTime()+math.Clamp((tonumber(duration) or 12)+1,1,30)}
	return true
end

if SERVER then
hook.Add("PlayerSpawn","HS2_ClearPillFinishLock",function(ply) ply.HS2_PillFinishLock=nil end)
hook.Add("PlayerDeath","HS2_ClearPillFinishLock",function(ply) ply.HS2_PillFinishLock=nil end)
hook.Add("HS2_RoundEnd","HS2_ClearPillFinishLocks",function()
	for _,ply in ipairs(player.GetAll()) do ply.HS2_PillFinishLock=nil end
end)
util.AddNetworkString("PILLSJUMPCAM")
util.AddNetworkString("AkaMantoKillCooldown")

--[[ 1) безопасная атака Aka Manto ]]
local function HS2_AkaMantoAttack(ply, ent)
		if ply._postKillCooldown then return end
		if ply._isSilent then return end
		if ply._silenceJustEnded and CurTime() - ply._silenceJustEnded < 2 then return end
		if ply._akaKillBusy then return end

		local pill = ent:GetPuppet()
		if not IsValid(pill) then return end

		local entity = nil
		for _, v in ipairs(ents.FindInSphere(ent:LocalToWorld(Vector(0, 0, 50)), 60)) do
			if HS2_PillVictimOK(v, ply) and not v:IsFlagSet(FL_FROZEN) then -- frozen = уже в чьём-то скримере
				entity = v
				break
			end
		end

		if not IsValid(entity) then return end
		if not HS2_PillFinisherGate(ply,ent,entity,0.7) then return end

		ply._akaKillBusy = true

		entity:Freeze(true)
		entity:AddFlags(FL_NOTARGET)
		entity:DrawViewModel(false)
		pcall(entity.SetActiveWeapon, entity, NULL)
		net.Start('PILLSJUMPCAM')
		net.WriteEntity(pill)
		net.WriteBool(true)
		net.Send(entity)

		entity:SetPos(pill:GetPos() + pill:GetForward() * 75)
		ply:Freeze(true)
		ent:PillAnim('jumpscare')
		ent:PillSound('jumpscare')

		timer.Simple(0.7, function()
			-- киллера размораживаем ВСЕГДА, что бы ни случилось с жертвой
			if IsValid(ply) then
				ply:Freeze(false)
				ply._akaKillBusy = false
			end

			if not IsValid(entity) then return end

			local function ReleaseVictim()
				if IsValid(pill) then
					net.Start('PILLSJUMPCAM')
					net.WriteEntity(pill)
					net.WriteBool(false)
					net.Send(entity)
				end
				entity:RemoveFlags(FL_NOTARGET)
				entity:Freeze(false)
				entity:DrawViewModel(true)
			end

			-- за 0.7 c жертва умерла/ушла в наблюдатели или киллер пропал -> просто отпускаем
			if not IsValid(ent) or not IsValid(ply) or not entity:Alive()
				or entity:GetObserverMode() ~= OBS_MODE_NONE then
				ReleaseVictim()
				return
			end

			local finalRagdoll = ents.Create("prop_ragdoll")
			if IsValid(finalRagdoll) then
				finalRagdoll:SetModel(entity:GetModel())
				finalRagdoll:SetPos(entity:GetPos())
				finalRagdoll:SetAngles(entity:GetAngles())
				finalRagdoll:Spawn()
				-- не толкает игроков/пропы и не застревает в дверях
				finalRagdoll:SetCollisionGroup(COLLISION_GROUP_DEBRIS)

				for i = 0, entity:GetBoneCount() - 1 do
					local phys = finalRagdoll:GetPhysicsObjectNum(i)
					if IsValid(phys) then
						local pos, ang = entity:GetBonePosition(i)
						if pos then
							phys:SetPos(pos)
							phys:SetAngles(ang)
						end
						phys:Wake()
					end
				end

				local headBone = finalRagdoll:LookupBone("ValveBiped.Bip01_Head1")
				if headBone then finalRagdoll:ManipulateBoneScale(headBone, Vector(0, 0, 0)) end

				SafeRemoveEntityDelayed(finalRagdoll, 20)
			end

			ReleaseVictim()
			entity:Kill(ply)

			ply._postKillCooldown = true
			ply:SetWalkSpeed(70)
			ply:SetRunSpeed(70)
			ply:SetNWBool("AkaManto_PostKillCooldown", true)
			ent.formTable.anims.default.run = "walk"

			net.Start("AkaMantoKillCooldown")
			net.Send(ply)

			local cdName = "AkaManto_PostKillCooldown_" .. ply:SteamID()
			timer.Create(cdName, 0.1, 30, function()
				if not IsValid(ply) or not ply._postKillCooldown then
					timer.Remove(cdName)
					return
				end
				ply:SetWalkSpeed(70)
				ply:SetRunSpeed(70)
			end)

			timer.Simple(3, function()
				if IsValid(ply) then
					ply._postKillCooldown = false
					ply:SetNWBool("AkaManto_PostKillCooldown", false)
					if IsValid(ent) then
						ply:SetWalkSpeed(ply._savedWalkSpeed or HS2_KWalkU())
						ply:SetRunSpeed(ply._savedRunSpeed or HS2_KRunU())
						ent.formTable.anims.default.run = ply._savedRunAnim or "walkfast"
					end
				end
			end)
		end)

		timer.Simple(3, function() if IsValid(ply) then ply.OnHold = false end end)
		timer.Simple(10, function() if IsValid(ent) then ent.killlineplaying = false end end)
end

local function HS2_PatchPills()
	if type(pk_pills) ~= "table" or not isfunction(pk_pills.getPillTable) then return end
	local t = pk_pills.getPillTable("pill_pakamanto")
	if not t or not t.attack then return end
	if t.attack.func ~= HS2_AkaMantoAttack then
		t.attack.func = HS2_AkaMantoAttack
		print("[HS2] pill_pakamanto: атака заменена безопасной (только живые выжившие)")
	end
end

hook.Add("InitPostEntity", "HS2_PillFixPatch", HS2_PatchPills)
-- пак может перерегистрировать форму позже (lua refresh) -> проверяем периодически
timer.Create("HS2_PillFixPatch", 10, 0, HS2_PatchPills)

--[[ 2) + 3) урон от пиллов ]]
local function PillUserOf(ent)
	if not IsValid(ent) then return nil end
	if ent:IsPlayer() then
		if pk_pills and isfunction(pk_pills.getMappedEnt) and IsValid(pk_pills.getMappedEnt(ent)) then return ent end
		return nil
	end
	if isfunction(ent.GetPillUser) then
		local u = ent:GetPillUser()
		if IsValid(u) then return u end
	end
	-- кукла пилла (pill_puppet) — ребёнок костюма
	local p = ent:GetParent()
	if IsValid(p) and isfunction(p.GetPillUser) then
		local u = p:GetPillUser()
		if IsValid(u) then return u end
	end
	return nil
end

hook.Add("EntityTakeDamage", "HS2_PillFixDamage", function(target, dmg)
	local user = PillUserOf(dmg:GetAttacker()) or PillUserOf(dmg:GetInflictor())
	if not user or target == user then return end
	local owner = PillUserOf(target)
	if owner and owner ~= user and owner:Team() == TEAM_HS_KILLER and user:Team() == TEAM_HS_KILLER
		and GetGlobalInt("HS2_State", 0) == 1 then
		owner.HS2_KillerFriendlyFireAt = CurTime()
		return true
	end

	if target:IsPlayer() then
		if GetGlobalInt("HS2_State", 0) ~= 1 then return end
		if target:Team() == TEAM_HS_KILLER and user:Team() == TEAM_HS_KILLER and target ~= user then
			target.HS2_KillerFriendlyFireAt = CurTime()
			return true
		end
		if not HS2_PillVictimOK(target, user) then return true end
		return
	end

	-- своё имущество пилла (кукла, камера, ловушки) не трогаем; чужой пилл (второй киллер в Double Trouble) не ранится
	if owner == user then return end
	if owner then return true end

	local class = target:GetClass()
	local door = class == "func_door" or class == "func_door_rotating" or class == "prop_door_rotating"
	if door then return end
	return true
end)

--[[ 4) Kill() по наблюдателю в раунде игнорируется (пиллы зовут Kill напрямую) ]]
do
	local meta = FindMetaTable("Player")
	if not meta.HS2_OrigKill then
		meta.HS2_OrigKill = meta.Kill
		meta.Kill = function(self, ...)
			-- A guarded/cancelled native finisher must not leave the
			-- surviving victim immune to further M1 for the timeout.
			local finishing=self.HS2_PillFinishLock
			if finishing and finishing.killer==select(1,...) then self.HS2_PillFinishLock=nil end
			local priorCredit = self.HS2_KillCredit
			self.HS2_KillCredit = nil
			local blockedAt = self.HS2_KillerFriendlyFireAt
			-- r42: в Double Trouble киллер неубиваем для всех, кроме админского !slay
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and self:Team() == TEAM_HS_KILLER
				and not self.HS2_AllowKill and HS2.IsDoubleTrouble and HS2.IsDoubleTrouble() then return end
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and self:Team() == TEAM_HS_KILLER and blockedAt and CurTime() - blockedAt < 0.5 then return end
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and HS2_IsVoiceSpec and HS2_IsVoiceSpec(self) then return end
			-- набор персонажа может перехватить убийство (блок The Angel, неуязвимость после возрождения)
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and hook.Run("HS2_PreKill", self) == true then return end
			local credit = select(1, ...)
			if IsValid(credit) and credit:IsPlayer() and credit ~= self and credit:Team() == TEAM_HS_KILLER then
				self.HS2_KillCredit = credit
			elseif IsValid(priorCredit) and priorCredit:IsPlayer() and priorCredit:Team() == TEAM_HS_KILLER then
				self.HS2_KillCredit = priorCredit
			end
			return meta.HS2_OrigKill(self, ...)
		end
	end
	if meta.KillSilent and not meta.HS2_OrigKillSilent then
		meta.HS2_OrigKillSilent = meta.KillSilent
		meta.KillSilent = function(self, ...)
			local finishing=self.HS2_PillFinishLock
			if finishing and finishing.killer==select(1,...) then self.HS2_PillFinishLock=nil end
			local priorCredit = self.HS2_KillCredit
			self.HS2_KillCredit = nil
			local blockedAt = self.HS2_KillerFriendlyFireAt
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and self:Team() == TEAM_HS_KILLER
				and not self.HS2_AllowKill and HS2.IsDoubleTrouble and HS2.IsDoubleTrouble() then return end
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and self:Team() == TEAM_HS_KILLER and blockedAt and CurTime() - blockedAt < 0.5 then return end
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and HS2_IsVoiceSpec and HS2_IsVoiceSpec(self) then return end
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and hook.Run("HS2_PreKill", self) == true then return end
			local credit = select(1, ...)
			if IsValid(credit) and credit:IsPlayer() and credit ~= self and credit:Team() == TEAM_HS_KILLER then
				self.HS2_KillCredit = credit
			elseif IsValid(priorCredit) and priorCredit:IsPlayer() and priorCredit:Team() == TEAM_HS_KILLER then
				self.HS2_KillCredit = priorCredit
			end
			if not self.HS2_InternalKill and GetGlobalInt("HS2_State", 0) == 1 and isfunction(HS2_AccountSurvivorDeath) then
				HS2_AccountSurvivorDeath(self, self.HS2_KillCredit)
				self.HS2_KillAccounted = true
			end
			local result = meta.HS2_OrigKillSilent(self, ...)
			timer.Simple(0, function() if IsValid(self) then self.HS2_KillAccounted = nil end end)
			return result
		end
	end
end

-- Timed WH markers are presentation state only. Clear them on lifecycle transitions so
-- respawned players and role changes cannot inherit an old reveal.
local function HS2_ClearPlayerWHState(ply)
	if not IsValid(ply) then return end
	ply.HS2_ExeWHNext = nil
	ply:SetNWInt("HS2_WHLife", (ply:GetNWInt("HS2_WHLife", 0) + 1) % 65536)
	local pill = HS2.GetPillEnt(ply)
	if IsValid(pill) then
		local form = pill:GetPillForm()
		if form == "pill_gentoi_nosey" then
			pill:SetNWFloat("HS2_NoseyWHUntil", 0)
			pill:SetNWInt("lasttimeusedNOSEYSCAN", 0)
		end
		if form == "PIll_rachel_ah" then pill:SetNWInt("Rwallhaks", 0) end
		if form == "rpp_herobrine" then pill:SetNWFloat("_rpp_SpectralSightcd", 0) end
		if form == "pill_indo" then
			pill:SetNWInt("Swallhaks", 0)
			pill:SetNWFloat("HS2_IndoRoarWHUntil", 0)
			pill.HS2_IndoRoarTargets = nil
		end
	end
	ply:SetNWFloat("HS2_WH_EXE", 0)
	ply:SetNWFloat("HS2_WH_ONI", 0)
	ply:SetNWFloat("HS2_WH_BON", 0)
	ply:SetNWFloat("HS2_MarkUntil", 0)
	ply:SetNWFloat("HS2_NGExposedUntil", 0)
	ply:SetNWFloat("HS2_TrapRevealUntil", 0)
	ply:SetNWFloat("HS2_TrapRevealLen", 0)
	ply:SetNWFloat("HS2_TrapAuraUntil", 0)
	ply:SetNWInt("OutlineEntity_locust_gen", 0)
	ply:SetNW2Float("outline_witheredbon_gentoi_distance", 0)
	ply:SetNW2Float("outline_witheredbon_gentoi", 0)
	ply:SetNWFloat("_rpp_hallucinationhighlight", 0)
	ply:SetNWBool("EXETrap", false)
	ply:SetNWBool("EYXjumpscare", false)
	ply:SetNWBool("EYXjumpscare2", false)
	ply:SetNWBool("vitaHL", false)
	ply:SetNWBool("bonHL", false)
	ply:SetNWBool("PRwallhaksmod", false)
	ply:SetNWBool("PRwallhaks", false)
	ply:SetNWBool("AkaManto_SilentMode", false)
end

hook.Add("PlayerDeath", "HS2_ClearPlayerWHState", HS2_ClearPlayerWHState)
hook.Add("PlayerSpawn", "HS2_ClearPlayerWHState", HS2_ClearPlayerWHState)
hook.Add("PlayerDisconnected", "HS2_ClearPlayerWHState", HS2_ClearPlayerWHState)
hook.Add("OnPlayerChangedTeam", "HS2_ClearPlayerWHState", HS2_ClearPlayerWHState)
hook.Add("PlayerChangedTeam", "HS2_ClearPlayerWHStateCompat", HS2_ClearPlayerWHState)
hook.Add("HS2_RoundEnd", "HS2_ClearRoundWHState", function()
	for _, ply in ipairs(player.GetAll()) do HS2_ClearPlayerWHState(ply) end
end)

local function HS2_ClearWHIfNoLiveKiller()
	for _, killer in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
		if HS2_WH_IsRoundPlayer(killer, TEAM_HS_KILLER) then return end
	end
	for _, ply in ipairs(player.GetAll()) do HS2_ClearPlayerWHState(ply) end
end
hook.Add("PlayerDeath", "HS2_ClearWHIfLastKillerDies", function(ply)
	if IsValid(ply) and ply:Team() == TEAM_HS_KILLER then timer.Simple(0, HS2_ClearWHIfNoLiveKiller) end
end)
hook.Add("PlayerChangedTeam", "HS2_ClearWHIfNoKillerTeamChange", function()
	timer.Simple(0, HS2_ClearWHIfNoLiveKiller)
end)
hook.Add("PlayerDisconnected", "HS2_ClearWHIfNoKillerDisconnect", function()
	timer.Simple(0, HS2_ClearWHIfNoLiveKiller)
end)
hook.Add("OnPlayerChangedTeam", "HS2_ClearWHIfNoKillerTeamChangeCompat", function()
	timer.Simple(0, HS2_ClearWHIfNoLiveKiller)
end)

--[[ 5) WH Sonic.EXE: global pulse to all living survivors every hs2_exe_wh_interval seconds.
     The old expanding/radius scan made survivors wait until they entered its area.
     Interval and reveal duration stay unchanged; only target selection becomes immediate. ]]
timer.Create("HS2_ExeWH", 0.5, 0, function()
	if GetGlobalInt("HS2_State", 0) ~= 1 or not (pk_pills and isfunction(pk_pills.getMappedEnt)) then return end

	local now = CurTime()
	local interval = math.max(3, GetConVar("hs2_exe_wh_interval"):GetFloat())
	local dur = math.max(0.5, GetConVar("hs2_exe_wh_time"):GetFloat())
	-- hs2_exe_wh_radius remains as a legacy convar for saved configurations; it is not used.

	for _, ply in ipairs(player.GetAll()) do
		local pill = HS2_WH_IsRoundPlayer(ply, TEAM_HS_KILLER) and HS2.GetPillEnt(ply)
		local ft = IsValid(pill) and pill.formTable or nil

		if ft and ft.exe_initialize then
			if not ply.HS2_ExeWHNext then
				ply.HS2_ExeWHNext = now + interval
			elseif now >= ply.HS2_ExeWHNext then
				ply.HS2_ExeWHNext = now + interval

				if isfunction(pill.PillSound) then pcall(pill.PillSound, pill, "detect") end

				for _, v in ipairs(team.GetPlayers(TEAM_HS_SURVIVOR)) do
					if HS2_WH_IsLiveSurvivor(v) then v:SetNWFloat("HS2_WH_EXE", now + dur) end
				end
			end
		else
			ply.HS2_ExeWHNext = nil
		end
	end
end)
end

--[[ 6) r19: Withered Bon — анимация переноски (родная анимация пака «holding», только руки) ]]
if CLIENT then
	local CARRY_SEQ = "holding"
	local list, nextScan = {}, 0

	-- кости рук: UpperArm.L/R и всё, что ниже них (кисти, пальцы) — ровно те кости, на которые
	-- в модели пака действует последовательность «holding»
	local function ArmBones(ent)
		local mdl = ent:GetModel() or ""
		ent.HS2_ArmMdl = ent.HS2_ArmMdl or {}
		if ent.HS2_ArmMdl[mdl] then return ent.HS2_ArmMdl[mdl] end
		local out, isArm = {}, {}
		for b = 0, (ent:GetBoneCount() or 0) - 1 do
			local nm = string.lower(ent:GetBoneName(b) or "")
			local par = ent:GetBoneParent(b)
			if string.find(nm, "upperarm", 1, true) or (par and par >= 0 and isArm[par]) then
				isArm[b] = true
				if par and par >= 0 then out[#out + 1] = { b = b, p = par } end
			end
		end
		ent.HS2_ArmMdl[mdl] = out
		return out
	end

	local function Helper(ent)
		local h = ent.HS2_CarryHelper
		if IsValid(h) and h:GetModel() == ent:GetModel() then return h end
		if IsValid(h) then h:Remove() end
		h = ClientsideModel(ent:GetModel(), RENDERGROUP_OPAQUE)
		if not IsValid(h) then return end
		h:SetNoDraw(true)
		local seq = h:LookupSequence(CARRY_SEQ)
		if not seq or seq < 0 then
			h:Remove()
			ent.HS2_CarryNoSeq = ent:GetModel()
			ent.HS2_CarryRetry = CurTime() + 1
			return
		end
		h:ResetSequence(seq)
		h.HS2_Dur = math.max(0.1, h:SequenceDuration(seq))
		ent.HS2_CarryHelper = h
		ent.HS2_CarryNoSeq = nil
		ent.HS2_CarryRetry = nil
		return h
	end

	--[[ r43: позу «holding» считаем ЗАРАНЕЕ, в Think. Внутри BuildBonePositions нельзя
	     звать SetupBones у другого энтити: это вложенная сборка костей, из-за неё модель
	     уходила в ссылочную (T/A) позу с разворотом. Здесь только кэш относительных матриц. ]]
	local function Precompute(ent)
		local h = Helper(ent)
		if not IsValid(h) then return end
		h:SetPos(ent:GetPos())
		h:SetAngles(ent:GetAngles())
		if h:GetModelScale() ~= ent:GetModelScale() then h:SetModelScale(ent:GetModelScale(), 0) end
		local phase = ent.HS2_CarryStart and math.max(0, CurTime() - ent.HS2_CarryStart) / h.HS2_Dur or 0
		h:SetCycle(phase % 1)
		h:InvalidateBoneCache()
		h:SetupBones()

		local pose = ent.HS2_CarryPose or {}
		for _, a in ipairs(ArmBones(ent)) do
			local hp, hb = h:GetBoneMatrix(a.p), h:GetBoneMatrix(a.b)
			local inv = hp and hp:GetInverse()
			pose[a.b] = (inv and hb) and (inv * hb) or nil
		end
		ent.HS2_CarryPose = pose
	end

	local function Build(ent)
		local w = ent.HS2_CarryW or 0
		if w <= 0.01 then return end
		local pose = ent.HS2_CarryPose
		if not pose then return end
		for _, a in ipairs(ArmBones(ent)) do
			local rel, ep, eb = pose[a.b], ent:GetBoneMatrix(a.p), ent:GetBoneMatrix(a.b)
			if rel and ep and eb then
				local tgt = ep * rel
				if w < 0.99 then
					local m = Matrix()
					m:SetTranslation(LerpVector(w, eb:GetTranslation(), tgt:GetTranslation()))
					m:SetAngles(LerpAngle(w, eb:GetAngles(), tgt:GetAngles()))
					m:SetScale(tgt:GetScale())
					tgt = m
				end
				ent:SetBoneMatrix(a.b, tgt)
			end
		end
	end

	hook.Add("Think", "HS2_BonCarryAnim", function()
		local now = CurTime()
		if now > nextScan then
			nextScan = now + 0.5
			list = ents.FindByClass("pill_bon_overide_puppet")
			if #list == 0 then list = ents.FindByClass("pill_puppet") end
		end
		local ft = FrameTime()
		for _, e in ipairs(list) do
			if IsValid(e) and (e.HS2_CarryNoSeq ~= e:GetModel() or now >= (e.HS2_CarryRetry or math.huge)) then
				local carrying = e:GetNW2Bool("HS2_BonCarry", false)
				if not carrying and isfunction(e.GetPillUser) then
					local user = e:GetPillUser()
					if IsValid(user) then carrying = user:GetNWBool("HS2_BonCarry", false) end
				end
				if carrying and not e.HS2_CarryStart then e.HS2_CarryStart = now end
				local want = carrying and 1 or 0
				e.HS2_CarryW = Lerp(math.min(1, ft * 8), e.HS2_CarryW or 0, want)
				if e.HS2_CarryW > 0.01 and not e.HS2_CarryCB then
					e.HS2_CarryCB = e:AddCallback("BuildBonePositions", Build)
				end
				-- кэш позы обновляем здесь, вне колбэка сборки костей
				if e.HS2_CarryW > 0.01 then Precompute(e) end
				if e.HS2_CarryW <= 0.01 and IsValid(e.HS2_CarryHelper) then
					e.HS2_CarryHelper:Remove()
					e.HS2_CarryHelper = nil
					e.HS2_CarryPose = nil
					e.HS2_CarryStart = nil
				end
			end
		end
	end)

	hook.Add("EntityRemoved", "HS2_BonCarryAnim", function(e)
		if IsValid(e.HS2_CarryHelper) then e.HS2_CarryHelper:Remove() end
	end)
	return
end

-- r22 (Double Trouble): способности и ловушки киллера не наносят урон второму киллеру
-- (ловушка и рывок EXE, прыжок и скример EYX и т.п.). Урон самому себе не трогаем.
if SERVER then
	local function HS2_DamageOwner(e)
		if not IsValid(e) or e:IsPlayer() then return e end
		local o = isfunction(e.GetPillUser) and e:GetPillUser() or nil
		if not IsValid(o) then o = e:GetOwner() end
		if not IsValid(o) and IsValid(e.Owner) then o = e.Owner end
		return IsValid(o) and o or e
	end

	hook.Add("EntityTakeDamage", "HS2_DTNoFriendlyFire", function(target, dmg)
		if not IsValid(target) or not target:IsPlayer() or target:Team() ~= TEAM_HS_KILLER then return end
		local att = HS2_DamageOwner(dmg:GetAttacker())
		if not (IsValid(att) and att:IsPlayer()) then att = HS2_DamageOwner(dmg:GetInflictor()) end
		if IsValid(att) and att:IsPlayer() and att ~= target and att:Team() == TEAM_HS_KILLER then
			return true
		end
	end)
end
