HS2 = HS2 or {}

--[[ ===== HS2 GEAR: фонарик выжившего на F + руки (hs2_hands) =====
     Адаптация двух аддонов прямо в режим, отдельные аддоны ставить НЕ нужно:
       * Shaky Flashlight (VManip only; original HS2 light controller) -> фонарик ТОЛЬКО у выживших, клавиша F.
         Полностью заменяет стандартный фонарик: ванильный в раунде у выживших заблокирован.
         Свет = ProjectedTexture С ТЕНЯМИ (стены/текстуры не пробивает), точка света
         не может оказаться за стеной (трасса от глаз), в руке видна модель фонаря.
         Чужие фонарики тоже видны (свет с тенями + блик на руке), число ограничено конваром.
         Новая модель Shaky использует встроенную библиотеку VManip; свет остаётся в HS2.
       * apex_legends_holster_melee_swep -> оружие hs2_hands (entities/weapons/hs2_hands.lua):
         только визуал рук у живых выживших, без урона/атак/звукового спама.
     Модели/звуки/текстуры лежат в content/ режима. Все конвары — в shared.lua (HS2_DEFAULTS_GEAR). ]]

HS2_HANDS_CLASS = "hs2_hands"
HS2_FLASH_TEXTURE = "models/shaky/fleshlight/flashlight001"
HS2_FLASH_MODEL = "models/shaky/weapons/flashlight/vmanip_flashlight.mdl"

-- выживший, который вправе держать фонарик/руки: живой, не наблюдатель, активный раунд
function HS2_GearAllowed(ply)
	if not IsValid(ply) or not ply:IsPlayer() then return false end
	if not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	if ply:Team() ~= TEAM_HS_SURVIVOR then return false end
	return GetGlobalInt("HS2_State", 0) == 1
end

function HS2_FlashAllowed(ply)
	local cv = GetConVar("hs2_flash_enabled")
	if cv and not cv:GetBool() then return false end
	
	-- Базовая проверка (живой, не в режиме наблюдения и т.д.)
	if not HS2_GearAllowed(ply) then return false end
	
	-- НОВАЯ ПРОВЕРКА: Блокируем фонарик, если игрок сейчас смотрит в мониторы камер
	if IsValid(ply) and ply:GetNWFloat("HS2_NGWatchUntil", 0) > CurTime() then
		return false
	end
	
	return true
end


if SERVER then
	-- util.IsValidModel on clients requires a server-precached model. Resource.AddFile alone does not precache.
	if file.Exists(HS2_FLASH_MODEL, "GAME") then util.PrecacheModel(HS2_FLASH_MODEL) end
	--[[ ---------- раздача контента клиентам (dedicated) ---------- ]]
	for _, f in ipairs({
		"models/weapons/c_arms_apex.mdl",
		"models/shaky/weapons/flashlight/vmanip_flashlight.mdl",
		"materials/models/shaky/fleshlight/flashlight.vmt",
		"materials/models/shaky/fleshlight/flashlight.vtf",
		"materials/models/shaky/fleshlight/flashlight001.vtf",
		"materials/models/shaky/fleshlight/flashlight_ao.vtf",
		"materials/models/shaky/fleshlight/flashlight_n.vtf",
		"materials/models/shaky/fleshlight/glass.vmt",
		"materials/models/shaky/fleshlight/lightoff.vmt",
		"materials/models/shaky/fleshlight/lightwarp_metallic.vtf",
		"materials/models/shaky/fleshlight/light_off.vtf",
		"materials/models/shaky/fleshlight/phongwarp_metal.vtf",
		"sound/shaky_flashlight/flashlight_toggle.wav",
		"models/weapons/c_slog_vm_flashlight.mdl",
		"materials/effects/vmanip_flashlight.vmt",
		"materials/effects/vmanip_flashlight.vtf",
		"materials/models/weapons/v_models/arc_vm_flashlight/flashlight_ultrafire_wf-501b_lod0.vmt",
		"materials/models/weapons/v_models/arc_vm_flashlight/flashlight_ultrafire_wf-501b_lod0_diff.vtf",
		"materials/models/weapons/v_models/arc_vm_flashlight/flashlight_ultrafire_wf-501b_lod0_nrm.vtf",
		"materials/models/weapons/v_models/arc_vm_flashlight/flashlight_ultrafire_wf-501b_lod0_gloss.vtf",
		"sound/wbk/flashlight_enable.wav",
		"materials/hs2/hud/lms_start.png",
		"materials/hs2/hud/lms_start_1.png",
		"materials/hs2/hud/lms_start_2.png",
		"materials/hs2/hud/lms_start_3.png",
		"materials/hs2/hud/lms_start_4.png",
		"materials/hs2/hud/lms_start_5.png",
		"materials/hs2/hud/lms_start_6.png",
		"materials/hs2/hud/voice_plate.png",
	}) do
		if file.Exists(f, "GAME") then
			resource.AddFile(f) -- для .mdl движок сам добавляет .vvd/.vtx
		else
			print("[HS2 GEAR] нет файла на сервере: " .. f)
		end
	end

	--[[ ---------- руки: всегда по ТЕКУЩЕЙ модели игрока ----------
	     Sandbox берёт руки из cl_playermodel (модель, выбранная до захода на сервер), поэтому
	     после смены модели режимом (персонаж, косметика, роль) руки оставались старыми.
	     Здесь руки считаются от ply:GetModel(), а при любой смене модели пересоздаются. ]]
	local function HandsInfoFor(ply)
		local name = player_manager.TranslateToPlayerModelName(ply:GetModel() or "")
		local info = player_manager.TranslatePlayerHands(name)
		if not info or not info.model or not util.IsValidModel(info.model) then
			info = player_manager.TranslatePlayerHands("kleiner")
		end
		return info
	end

	function GM:PlayerSetHandsModel(ply, ent)
		local info = HandsInfoFor(ply)
		if not IsValid(ent) or not info or not info.model then return end
		ent:SetModel(info.model)
		ent:SetSkin(info.matchBodySkin and ply:GetSkin() or (info.skin or 0))
		ent:SetBodyGroups(info.body or "0000000")
	end

	-- пересоздать руки, если модель игрока сменилась или рук нет
	function HS2.SyncHands(ply, force)
		if not IsValid(ply) or not ply:Alive() then return end
		local mdl = string.lower(ply:GetModel() or "")
		local hands = ply:GetHands()
		if force or not IsValid(hands) or ply.HS2_HandsForModel ~= mdl then
			ply.HS2_HandsForModel = mdl
			ply.HS2_HandsForSkin = ply:GetSkin()
			ply:SetupHands()
		elseif ply.HS2_HandsForSkin ~= ply:GetSkin() then
			ply.HS2_HandsForSkin = ply:GetSkin()
			local info = HandsInfoFor(ply)
			if info and info.matchBodySkin then hands:SetSkin(ply:GetSkin()) end
		end
	end

	hook.Add("PlayerSpawn", "HS2_HandsSyncSpawn", function(ply)
		timer.Simple(0.1, function() HS2.SyncHands(ply, true) end)
	end)

	-- смена роли / модели посреди жизни (косметика, персонаж, LMS и т.п.) ловится этим таймером
	timer.Create("HS2_HandsSync", 0.5, 0, function()
		for _, ply in ipairs(player.GetAll()) do
			HS2.SyncHands(ply)
		end
	end)

	hook.Add("OnPlayerChangedTeam", "HS2_HandsSyncTeam", function(ply)
		timer.Simple(0.2, function() HS2.SyncHands(ply, true) end)
	end)

	function HS2.GiveSurvGear(ply)
		if not HS2_GearAllowed(ply) then return end

		-- без gmod_hands у c_arms_apex (модель только с анимациями) рук не видно вообще
		HS2.SyncHands(ply)

		local sw = ply:GetWeapon(HS2_HANDS_CLASS)
		if not IsValid(sw) then
			sw = ply:Give(HS2_HANDS_CLASS)
			if not IsValid(sw) then return end
		end

		ply:DrawViewModel(true)

		-- оружие персонажа: Luck — Desert Eagle, Night-Guard — шокер (из Pack 1).
		-- Выдаём в инвентарь, а если в руках ничего нет — сразу берём в руки.
		local cid = ply:GetNWString("HS2_CharID", "")
		local want = (cid == "survivor_luck" and "weapon_tfa_udeagle1") or (cid == "survivor_nightguard" and "weapon_taser") or nil
		if want and weapons.GetStored(want) and not ply:HasWeapon(want) then
			local w = ply:Give(want)
			if IsValid(w) and not IsValid(ply:GetActiveWeapon()) then pcall(ply.SelectWeapon, ply, want) end
		end
		-- руки только выдаются: на них НЕ переключаем, текущее оружие остаётся в руках.
		-- выбираем руки лишь когда в руках нет вообще ничего (сразу после спавна)
		if not IsValid(ply:GetActiveWeapon()) then
			ply:SelectWeapon(HS2_HANDS_CLASS)
		end
	end

	-- PlayerSpawn-хук идёт ДО GM:PlayerSpawn (там ставится модель) -> выдаём в следующий тик
	hook.Add("PlayerSpawn", "HS2_SurvGearGive", function(ply)
		timer.Simple(0, function()
			if IsValid(ply) then HS2.GiveSurvGear(ply) end
		end)
	end)

	-- r21: оружие персонажа снимаем вместе с руками. Раньше выданные Desert Eagle и шокер
	-- оставались в инвентаре после раунда, и их было видно в лобби.
	local CHAR_WEAPONS = { "weapon_tfa_udeagle1", "weapon_taser" }

	function HS2.StripSurvWeapons(ply)
		if not IsValid(ply) then return end
		if ply:HasWeapon(HS2_HANDS_CLASS) then ply:StripWeapon(HS2_HANDS_CLASS) end
		for _, cls in ipairs(CHAR_WEAPONS) do
			if ply:HasWeapon(cls) then ply:StripWeapon(cls) end
		end
	end

	timer.Create("HS2_SurvGearWatch", 1, 0, function()
		for _, ply in ipairs(player.GetAll()) do
			if HS2_GearAllowed(ply) then
				HS2.GiveSurvGear(ply)
			else
				HS2.StripSurvWeapons(ply)
			end
		end
	end)

	-- страховка: руки не наносят урон ни одним путём
	hook.Add("EntityTakeDamage", "HS2_GearNoDamage", function(target, dmg)
		local infl = dmg:GetInflictor()
		if IsValid(infl) and infl:GetClass() == HS2_HANDS_CLASS then return true end
	end)

-- В начале функции, где обрабатывается нажатие F:


	--[[ ---------- фонарик: F переключает, сервер — единственный источник состояния ----------
	     Состояние в NW2 (часть снапшота энтити): игрок, вошедший позже или подошедший из-за
	     пределов PVS, получает актуальное значение вместе с самой энтити. Старый NWBool шёл
	     отдельным каналом и у «спящих» (dormant) игроков мог остаться устаревшим. ]]
	local function SetFlash(ply, on, silent)
		if ply:GetNW2Bool("HS2_FlashOn", false) == on then return end
		ply:SetNW2Bool("HS2_FlashOn", on)
		if not silent then
			local snd = file.Exists("sound/shaky_flashlight/flashlight_toggle.wav", "GAME") and "shaky_flashlight/flashlight_toggle.wav" or "wbk/flashlight_enable.wav"
			ply:EmitSound(snd, 60, on and 100 or 92, 0.8)
		end
	end

	hook.Add("PlayerButtonDown", "HS2_FlashKey", function(ply, btn)
		if not HS2_KeyHit(ply, btn, "hs2_key_flash") then return end
		if not HS2_FlashAllowed(ply) then return end
		if (ply.HS2_NextFlash or 0) > CurTime() then return end
		ply.HS2_NextFlash = CurTime() + 0.35
		SetFlash(ply, not ply:GetNW2Bool("HS2_FlashOn", false))
	end)

	-- гасим сам при смерти/смене роли/конце раунда/наблюдении
	timer.Create("HS2_FlashGuard", 0.25, 0, function()
		for _, ply in ipairs(player.GetAll()) do
			if ply:GetNW2Bool("HS2_FlashOn", false) and not HS2_FlashAllowed(ply) then
				SetFlash(ply, false, true)
			end
		end
	end)

	hook.Add("PlayerDeath", "HS2_FlashOffDeath", function(ply)
		if IsValid(ply) then SetFlash(ply, false, true) end
	end)

	-- чужой фонарь светит и туда, где самого игрока ещё не видно: включённые фонари в пределах
	-- дальности луча добавляем в PVS смотрящего, иначе их владелец «спит» и свет не рисуется
	hook.Add("SetupPlayerVisibility", "HS2_FlashPVS", function(viewer)
		local reach = GetConVar("hs2_flash_distance"):GetFloat() + 1500
		local vpos = viewer:GetPos()

		for _, p in ipairs(player.GetAll()) do
			if p ~= viewer and p:GetNW2Bool("HS2_FlashOn", false) and p:GetPos():DistToSqr(vpos) < reach * reach then
				AddOriginToPVS(p:EyePos())
			end
		end
	end)

	-- стандартный фонарик выжившим в раунде закрыт полностью (у киллеров блок в GM:PlayerSwitchFlashlight)
	hook.Add("PlayerSwitchFlashlight", "HS2_FlashVanillaBlock", function(ply, on)
		if not on then return end
		if GetGlobalInt("HS2_State", 0) ~= 1 then return end
		if IsValid(ply) and ply:Team() == TEAM_HS_SURVIVOR then return false end
	end)

	hook.Add("PlayerSpawn", "HS2_FlashOffSpawn", function(ply)
		SetFlash(ply, false, true)
		if ply:FlashlightIsOn() then ply:Flashlight(false) end
	end)

	return
end

--[[ ======================= CLIENT ======================= ]]

-- The generic embedded loader may not see gamemode Lua paths on a remote client.
-- Load only the missing HS2 VManip base, using the same relative path as AddCSLuaFile.
local existingVManip = rawget(_G, "VManip")
if not existingVManip or not isfunction(existingVManip.DrawHS2Gesture) then
	local ok, err = pcall(include, "addons/pack3_vmanip/lua/autorun/client/cl_vmanip.lua")
	if not ok then ErrorNoHalt("[HS2 GEAR] VManip load failed: " .. tostring(err) .. "\n") end
end

-- если аддоны всё же стоят отдельно — их хуки отключаем, иначе будет второй фонарь/VManip
local function HS2_KillAddonHooks()
	hook.Remove("PlayerBindPress", "FlashLight_KeyPress")
	hook.Remove("Think", "FlashLight_EnableFlashlight")
	if WBK_FlashlightObject and WBK_FlashlightObject.Remove then
		pcall(WBK_FlashlightObject.Remove, WBK_FlashlightObject)
		WBK_FlashlightObject = nil
	end
	WBK_FlashlightIsActive = false
end
hook.Add("InitPostEntity", "HS2_GearKillAddonHooks", HS2_KillAddonHooks)
timer.Create("HS2_GearKillAddonHooks", 5, 0, HS2_KillAddonHooks)

-- ванильный фонарь (impulse 100) у выжившего в раунде не срабатывает; переключение идёт через F на сервере
hook.Add("PlayerBindPress", "HS2_FlashBindBlock", function(ply, bind, pressed)
	if bind == "impulse 100" and IsValid(ply) and ply:Team() == TEAM_HS_SURVIVOR and GetGlobalInt("HS2_State", 0) == 1 then
		return true
	end
end)

-- звуковые события модели рук Apex глушим и тут (если аддон с soundscript'ами стоит отдельно)
hook.Add("EntityEmitSound", "HS2_HandsNoSpam", function(t)
	local n = t.OriginalSoundName
	if isstring(n) and string.sub(n, 1, 5) == "Apex_" then return false end
end)

local function CV(name, def)
	local c = GetConVar(name)
	return c and c:GetFloat() or def
end

local FL = {
	lights = {},       -- [ply] = ProjectedTexture
	glow = Material("sprites/light_glow02_add"),
	vm = { alpha = 0, nextTry = 0 },
}
HS2_FlashState = FL

-- точка света не может оказаться за стеной: трасса от глаз до желаемой точки
local function SafeOrigin(ply, eye, want)
	local tr = util.TraceLine({ start = eye, endpos = want, filter = ply, mask = MASK_SOLID })
	if tr.StartSolid or tr.AllSolid then return eye end
	if tr.Hit then
		local dir = want - eye
		dir:Normalize()
		return tr.HitPos - dir * 3
	end
	return want
end

-- ближняя плоскость теней: всё, что ближе её к точке света, в карту теней не попадает
-- (через такую стену свет прошёл бы насквозь), поэтому точку отводим от стены по лучу
local FLASH_NEAR_Z = 4

local function LightOrigin(ply, eye, want, ang)
	local pos = SafeOrigin(ply, eye, want)
	local fwd = ang:Forward()
	local gap = FLASH_NEAR_Z + 6
	local tr = util.TraceLine({ start = pos, endpos = pos + fwd * gap, filter = ply, mask = MASK_SOLID })

	if tr.Hit then
		pos = SafeOrigin(ply, eye, pos - fwd * (gap * (1 - tr.Fraction)))
	end

	return pos
end

-- если текстура аддона не скачалась, свет не рисовался бы вовсе: берём стандартную
local function FlashTexture()
	if FL.tex == nil then
		FL.tex = file.Exists("materials/" .. HS2_FLASH_TEXTURE .. ".vtf", "GAME") and HS2_FLASH_TEXTURE or "effects/flashlight001"
	end
	return FL.tex
end

-- клиенты без поддержки проецируемого света (mat_supportflashlight 0 / слабый шейдер)
local function NoProjected()
	local c = GetConVar("mat_supportflashlight")
	return (c and c:GetInt() == 0) or not render.SupportsPixelShaders_2_0()
end

-- дальность тени по пяти трассам в конусе: свет не достаёт дальше первой поверхности,
-- поэтому не «протекает» через пол/потолок в соседний этаж
local function ClampFar(ply, pos, ang, far, fov)
	local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
	local s = math.tan(math.rad(math.Clamp(fov, 1, 170) * 0.5)) * 0.7
	local best = 0
	for _, d in ipairs({ fwd, fwd + right * s, fwd - right * s, fwd + up * s, fwd - up * s }) do
		d = d:GetNormalized()
		local tr = util.TraceLine({ start = pos, endpos = pos + d * far, filter = ply, mask = MASK_SOLID_BRUSHONLY })
		best = math.max(best, tr.Fraction * far)
		if best >= far then break end
	end
	return math.Clamp(best + 64, 64, far)
end

local function LightFor(ply)
	local pt = FL.lights[ply]
	if pt and pt:IsValid() then return pt end
	pt = ProjectedTexture()
	if not pt or not pt:IsValid() then return nil end
	pt:SetTexture(FlashTexture())
	pt:SetEnableShadows(true) -- главное: тени = свет не проходит сквозь стены и текстуры
	pt:SetShadowFilter(0.1)
	pt:SetNearZ(FLASH_NEAR_Z)
	pt:SetColor(Color(255, 244, 226))
	FL.lights[ply] = pt
	return pt
end

local function KillLight(ply)
	local pt = FL.lights[ply]
	if pt and pt:IsValid() then pt:Remove() end
	FL.lights[ply] = nil
end

local function FirstPersonLocal(ply)
	return ply == LocalPlayer() and not ply:ShouldDrawLocalPlayer() and GetViewEntity() == ply
end

-- HS2 owns the light and server state; Shaky's model uses the existing VManip rig.
local FLASH_ANIM = "hs2_shaky_flashlight"
local function OwnGesture()
	local vm = rawget(_G, "VManip")
	return vm and isfunction(vm.IsActive) and isfunction(vm.GetCurrentAnim) and vm:IsActive() and vm:GetCurrentAnim() == FLASH_ANIM
end

local function RegisterFlashAnim()
	local vm = rawget(_G, "VManip")
	if not vm or not isfunction(vm.RegisterAnim) or not isfunction(vm.GetAnim) or not isfunction(vm.PlayAnim) then return false, "VManip API missing" end
	-- This is a clientside model; do not gate it on the server precache status.
	-- VManip validates the created clientside entities and the deploy sequence.
	if not file.Exists(HS2_FLASH_MODEL, "GAME") then return false, "model file missing: " .. HS2_FLASH_MODEL end
	if VManip:GetAnim(FLASH_ANIM) then return true end
	VManip:RegisterAnim(FLASH_ANIM, {
		model = "shaky/weapons/flashlight/vmanip_flashlight.mdl",
		sequence = "shaky_flashlight_deploy",
		lerp_peak = 0.75, lerp_speed_in = 0.65, lerp_speed_out = 0.25,
		lerp_curve = 1.25, speed = 1, startcycle = 0, loop = false,
		sounds = {}, segmented = true, preventquit = false,
		locktoply = false, cam_angint = {0, 0, 0}
	})
	return true
end

local function FlashVisualAllowed(ply)
	if not FirstPersonLocal(ply) or ply:InVehicle() or ply:KeyDown(IN_RELOAD)
		or ply:GetNWString("HS2_Emote", "") ~= "" or ply:GetNWBool("CinematicCamera", false)
		or (HS2_TP and HS2_TP.active) then return false end
	local wep, vm = ply:GetActiveWeapon(), ply:GetViewModel()
	if not IsValid(wep) or not IsValid(vm) then return false end
	if isfunction(wep.GetStatus) and wep:GetStatus() == 5 then return false end
	if vm:GetSequenceActivity(vm:GetSequence()) == ACT_VM_RELOAD then return false end
	return true
end

hook.Add("VManipSegmentFinish", "HS2_ShakySegment", function(name, segment, last)
	if name ~= FLASH_ANIM or last or not OwnGesture() then return end
	local ply = LocalPlayer()
	if IsValid(ply) and HS2_FlashAllowed(ply) and FlashVisualAllowed(ply)
		and ply:GetNW2Bool("HS2_FlashOn", false) then
		if VManip:PlaySegment("shaky_flashlight_idle") then VManip.Speed = 0.2
		else VManip:QuitHolding(FLASH_ANIM) end
	else
		if VManip:PlaySegment("shaky_flashlight_holster", true) then VManip.Speed = 1.4
		else VManip:QuitHolding(FLASH_ANIM) end
	end
end)

local function UpdateFlashGesture(ply, on, v)
	if not FlashVisualAllowed(ply) or not HS2_FlashAllowed(ply) then
		v.status = "first-person/weapon/role restriction"
		if OwnGesture() then VManip:Remove() end
		return
	end
	if OwnGesture() then
		v.status = "gesture active"
		if not on and not VManip.LastSegment then VManip:SetCycle(1) end
		return
	end
	if not on then v.status = "off" return end
	local vm = rawget(_G, "VManip")
	if not vm or not isfunction(vm.IsActive) then v.status = "VManip missing" return end
	if vm:IsActive() then v.status = "other gesture active" return end
	if CurTime() < v.nextTry then return end
	v.nextTry = CurTime() + 0.25
	local registered, why = RegisterFlashAnim()
	if not registered then
		v.status, v.nextTry = why, CurTime() + 1
		return
	end
	local played = vm:PlayAnim(FLASH_ANIM)
	v.status = played and "gesture started" or "VManip rejected PlayAnim (model, sequence or weapon restriction)"
	if not played then v.nextTry = CurTime() + 1 end
end

-- On-demand local diagnostics; no per-frame console spam and no server permissions required.
concommand.Add("hs2_flash_debug", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then print("[HS2 FLASH] LocalPlayer not ready") return end
	local vm = rawget(_G, "VManip")
	local weapon = ply:GetActiveWeapon()
	local gesture = vm and isfunction(vm.GetVMGesture) and vm:GetVMGesture()
	local hands = ply:GetHands()
	local post = hook.GetTable().PostDrawViewModel or {}
	print("[HS2 FLASH] on=" .. tostring(ply:GetNW2Bool("HS2_FlashOn", false)) .. " allowed=" .. tostring(HS2_FlashAllowed(ply)) .. " firstperson=" .. tostring(FirstPersonLocal(ply)))
	print("[HS2 FLASH] model=" .. tostring(file.Exists(HS2_FLASH_MODEL, "GAME")) .. " vmanip=" .. tostring(vm ~= nil) .. " hs2bridge=" .. tostring(vm and isfunction(vm.DrawHS2Gesture) or false) .. " renderhook=" .. tostring(isfunction(post.VManip)))
	print("[HS2 FLASH] weapon=" .. (IsValid(weapon) and weapon:GetClass() or "none") .. " viewmodel=" .. tostring(IsValid(ply:GetViewModel())) .. " gesture=" .. tostring(IsValid(gesture)) .. " status=" .. tostring(FL.vm.status))
	print("[HS2 FLASH] hands=" .. (IsValid(hands) and hands:GetModel() or "none") .. " baseVM=" .. (IsValid(ply:GetViewModel()) and ply:GetViewModel():GetModel() or "none"))
	if IsValid(gesture) then print("[HS2 FLASH] sequence=" .. tostring(gesture:GetSequenceName(gesture:GetSequence())) .. " cycle=" .. tostring(gesture:GetCycle())) end
end)

hook.Add("Think", "HS2_FlashLights", function()
	local me = LocalPlayer()
	if not IsValid(me) then
		for p in pairs(FL.lights) do KillLight(p) end
		if OwnGesture() then VManip:Remove() end
		FL.vm.alpha, FL.vm.origin = 0, nil
		return
	end
	local myOn = me:GetNW2Bool("HS2_FlashOn", false) and HS2_FlashAllowed(me)
	local v = FL.vm
	UpdateFlashGesture(me, myOn, v)
	local target = myOn and 1 or 0
	if not HS2_FlashAllowed(me) then v.alpha = 0
	else v.alpha = math.Approach(v.alpha, target, FrameTime() * (myOn and 5 or 8)) end

	-- свет: свой (с тенями всегда) + ближайшие чужие (с тенями, лимит)
	local far = math.Clamp(CV("hs2_flash_distance", 900), 64, 10000)
	local fov = math.Clamp(CV("hs2_flash_fov", 55), 5, 120)
	local bright = math.Clamp(CV("hs2_flash_brightness", 1.5), 0, 10)
	local maxOthers = math.floor(CV("hs2_flash_others_max", 4))
	local eyeMe = EyePos()

	local keep = {}
	local noPT = NoProjected()
	local dlights = 0

	-- мягкое пятно в точке, куда бьёт луч (без теней: для фонарей сверх лимита и для слабых ПК)
	local function Soft(p, eye, ang, intensity)
		if dlights >= 16 then return end
		local tr = util.TraceLine({ start = eye, endpos = eye + ang:Forward() * far, filter = p, mask = MASK_SOLID })
		if not tr.Hit or tr.HitSky or tr.StartSolid then return end
		local d = DynamicLight(p:EntIndex() + 8192)
		if not d then return end
		dlights = dlights + 1
		local dist = tr.Fraction * far
		d.Pos = tr.HitPos + tr.HitNormal * 8
		d.r, d.g, d.b = 255, 238, 214
		d.Brightness = bright * (intensity or 1) * 0.9 * (1 - tr.Fraction * 0.6)
		d.Size = math.Clamp(dist * math.tan(math.rad(fov * 0.5)) * 1.6, 32, 180)
		d.Decay = 0
		d.DieTime = CurTime() + 0.12
		d.Style = 0
	end

	local function Place(p, eye, want, ang, intensity)
		if noPT then Soft(p, eye, ang, intensity) return end
		local pt = LightFor(p)
		if not pt then Soft(p, eye, ang, intensity) return end
		local pos = LightOrigin(p, eye, want, ang)
		pt:SetTexture(FlashTexture())
		pt:SetPos(pos)
		pt:SetAngles(ang)
		pt:SetFarZ(ClampFar(p, pos, ang, far, fov))
		pt:SetFOV(fov)
		pt:SetBrightness(bright * (intensity or 1))
		pt:Update()
		keep[p] = true
	end

	if v.alpha > 0 then
		local eye = me:EyePos()
		local ang = me:EyeAngles()
		local want = eye + ang:Right() * 6 - ang:Up() * 4
		if FirstPersonLocal(me) and OwnGesture() then
			local vm = VManip:GetVMGesture()
			local att = IsValid(vm) and vm:GetAttachment(2)
			if att and att.Pos:DistToSqr(eye) < 80 * 80 then
				want = att.Pos - ang:Forward() * 3
			end
		end
		local delta = want - eye
		v.origin = LerpVector(math.min(1, FrameTime() * 18), v.origin or delta, delta)
		Place(me, eye, eye + v.origin, ang, v.alpha)
		-- The original Shaky addon adds a small local fill light near the lens.
		-- Use an entity-only light, not another world projector or a gameplay light.
		if FirstPersonLocal(me) and OwnGesture() then
			local fill = DynamicLight(me:EntIndex() + 16384, true)
			if fill then
				fill.pos = SafeOrigin(me, eye, eye + v.origin + ang:Forward() * 12)
				fill.r, fill.g, fill.b = 255, 242, 226
				fill.brightness = 0.2 * v.alpha
				fill.size, fill.decay, fill.dietime = 75, 1000, CurTime() + 0.1
			end
		end
	else
		v.origin = nil
	end

	-- приоритет: светят на меня / в кадре / ближе. Спящих (dormant) не отбрасываем —
	-- сервер добавляет их в PVS, а NW2 и углы глаз у них приходят
	local others = FL.otherCache or {}
	local myFwd = EyeAngles():Forward()
	local reach = (far + 1500) ^ 2
	if CurTime() >= (FL.nextOtherScan or 0) then
		FL.nextOtherScan = CurTime() + 0.12
		others = {}
	for _, p in ipairs(player.GetAll()) do
		if p ~= me and p:GetNW2Bool("HS2_FlashOn", false) and HS2_FlashAllowed(p) then
			local pe = p:EyePos()
			local dsq = pe:DistToSqr(eyeMe)
			if dsq < reach then
				local toMe = (eyeMe - pe):GetNormalized()
				local score = dsq
				if p:EyeAngles():Forward():Dot(toMe) > 0.5 then score = score * 0.25 end -- светит на меня
				if myFwd:Dot(-toMe) < 0 then score = score * 3 end -- за спиной
				others[#others + 1] = { p = p, s = score }
			end
		end
	end
	table.sort(others, function(a, b) return a.s < b.s end)
		FL.otherCache = others
	end
	local fallback = CV("hs2_flash_fallback", 1) > 0
	maxOthers = math.Clamp(maxOthers, 0, 7) -- движок рисует не больше 8 теневых источников
	local activeOthers = 0
	for _, o in ipairs(others) do
		local p = o.p
		if IsValid(p) and p ~= me and p:GetNW2Bool("HS2_FlashOn", false) and HS2_FlashAllowed(p) then
			local eye = p:EyePos()
			if eye:DistToSqr(eyeMe) < reach then
				activeOthers = activeOthers + 1
				local ang = p:EyeAngles()
				if activeOthers <= maxOthers then
					Place(p, eye, eye + ang:Forward() * 6 + ang:Right() * 6 - ang:Up() * 6, ang)
				elseif fallback then
					Soft(p, eye, ang)
				end
			end
		end
	end

	for p in pairs(FL.lights) do
		if not keep[p] then KillLight(p) end
	end
end)

-- блик-источник у чужих фонариков (со стенами проверяется глубиной — сквозь стены не виден)
hook.Add("PostDrawTranslucentRenderables", "HS2_FlashGlow", function(depth, sky)
	if depth or sky then return end
	local me = LocalPlayer()
	for p, pt in pairs(FL.lights) do
		if IsValid(p) and p ~= me and pt:IsValid() then
			local pos = pt:GetPos()
			render.SetMaterial(FL.glow)
			render.DrawSprite(pos, 18, 18, Color(255, 240, 210, 220))
		end
	end
end)

hook.Add("ShutDown", "HS2_FlashCleanup", function()
	for p in pairs(FL.lights) do KillLight(p) end
	if OwnGesture() then VManip:Remove() end
end)
