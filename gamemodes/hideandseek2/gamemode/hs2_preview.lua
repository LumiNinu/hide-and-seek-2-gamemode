--[[ HS2 r14: общие превью моделей для всех DModelPanel (меню персонажей, моделей, профиль, магазин, заставка)
     * анимация: idle -> walk -> любая «живая» последовательность; ragdoll/reference (T-поза) не берём;
     * камера сама подстраивается под габариты модели и размер панели — модель не крошечная и не обрезана;
     * мягкий свет (тёплый спереди, холодный контур), лёгкое покачивание/поворот. ]]

if SERVER then return end

local ACTS = { ACT_HL2MP_IDLE, ACT_IDLE, ACT_HL2MP_IDLE_PASSIVE, ACT_IDLE_RELAXED, ACT_HL2MP_WALK, ACT_WALK }
local NAMES = { "idle_all_01", "idle_all_02", "idle_passive", "idle", "Idle", "IDLE", "idle01", "idle1", "idle_01",
	"idle_subtle", "stand", "Stand", "walk_all", "walk", "Walk", "WALK", "walk01", "run", "Run" }
local BAD = { ragdoll = true, reference = true, ref = true, bindpose = true, tpose = true, ["t-pose"] = true }

-- выбрать нормальную анимацию; prefer — своя (эмоция), если есть
function HS2_PreviewIdle(ent, prefer)
	if not IsValid(ent) then return -1 end
	local seq = -1
	if isstring(prefer) then seq = ent:LookupSequence(prefer)
	elseif isnumber(prefer) then seq = ent:SelectWeightedSequence(prefer) end
	for _, a in ipairs(ACTS) do
		if seq >= 0 then break end
		seq = ent:SelectWeightedSequence(a)
	end
	for _, n in ipairs(NAMES) do
		if seq >= 0 then break end
		seq = ent:LookupSequence(n)
	end
	if seq < 0 then
		-- запасной вариант: первая последовательность с idle/walk в имени, потом первая не T-поза
		local list = ent:GetSequenceList() or {}
		local any
		for i, name in pairs(list) do
			local low = string.lower(name)
			if not BAD[low] then
				if string.find(low, "idle", 1, true) or string.find(low, "walk", 1, true) then seq = i break end
				any = any or i
			end
		end
		if seq < 0 then seq = any or -1 end
	end
	if seq >= 0 then
		ent:ResetSequence(seq)
		ent:SetCycle(0)
		ent:SetPlaybackRate(1)
	end
	return seq
end

-- r16: габариты по костям (GetRenderBounds у многих моделей огромный -> модель крошечная внизу)
local function Bounds(ent)
	local rmn, rmx = ent:GetRenderBounds()
	local n = ent:GetBoneCount() or 0
	if n < 2 then return rmn, rmx end
	-- r19: служебные кости (камера, корень, аттачи, IK, пропы) не часть тела — у Nosey кость «Camera»
	-- висит далеко от модели и раздувала рамку, из-за чего превью было крошечным
	local skip = { "camera", "cam", "origin", "root", "attach", "ik", "view", "target", "prop" }
	local pts = {}
	for i = 0, n - 1 do
		local nm = string.lower(ent:GetBoneName(i) or "")
		local bad = false
		for _, w in ipairs(skip) do
			if string.find(nm, w, 1, true) then bad = true break end
		end
		local m = not bad and ent:GetBoneMatrix(i)
		local p = m and m:GetTranslation()
		if p then pts[#pts + 1] = ent:WorldToLocal(p) end
	end
	if #pts < 2 then return rmn, rmx end
	-- выбросы: кости дальше 2.5 медиан от центра скелета отбрасываем
	local c = Vector(0, 0, 0)
	for _, p in ipairs(pts) do c = c + p end
	c = c / #pts
	local ds = {}
	for i, p in ipairs(pts) do ds[i] = p:Distance(c) end
	local sorted = table.Copy(ds)
	table.sort(sorted)
	local med = math.max(sorted[math.ceil(#sorted / 2)], 4)
	local mn, mx
	for i, p in ipairs(pts) do
		if ds[i] <= med * 2.5 then
			if mn then
				mn.x, mn.y, mn.z = math.min(mn.x, p.x), math.min(mn.y, p.y), math.min(mn.z, p.z)
				mx.x, mx.y, mx.z = math.max(mx.x, p.x), math.max(mx.y, p.y), math.max(mx.z, p.z)
			else
				mn, mx = Vector(p), Vector(p)
			end
		end
	end
	if not mn or mx.z - mn.z < 6 then return rmn, rmx end
	-- кости — это скелет: добавляем «мясо» (голова над последней костью, ступни, плечи)
	local h = mx.z - mn.z
	local pad = math.max(4, h * 0.08)
	mn = mn - Vector(pad, pad, math.min(pad, math.max(0, mn.z - rmn.z)))
	mx = mx + Vector(pad, pad, pad * 1.2)
	return mn, mx
end

local function Fit(mp, ent, opt)
	local mn, mx = Bounds(ent)
	local h = math.max(mx.z - mn.z, 8)
	local w = math.max(mx.x - mn.x, mx.y - mn.y, 8)
	local pw, ph = math.max(mp:GetWide(), 32), math.max(mp:GetTall(), 32)
	local fov = opt.fov or 34
	local ctr = (mn + mx) * 0.5
	local need = math.max(h, w * ph / pw) * (opt.margin or 1.08)
	if opt.head then -- иконка-портрет: верхняя часть тела
		ctr = Vector(ctr.x, ctr.y, mn.z + h * 0.8)
		need = math.max(h * 0.42, w * 0.8)
	end
	local dist = need * 0.5 / math.tan(math.rad(fov * 0.5)) + w * 0.5
	mp.hs2Ctr = ctr + Vector(0, 0, h * (opt.lift or 0))
	mp.hs2Dist = dist
	mp:SetFOV(fov)
	mp:SetLookAt(mp.hs2Ctr)
	mp:SetCamPos(mp.hs2Ctr + Vector(dist, 0, opt.head and 0 or h * 0.06))
end

-- настроить панель под модель; opt: fov, yaw (база), spin (градусов/с, 0 = без), sway, drag, prefer, light (Color), noLayout
function HS2_PreviewSetup(mp, mdl, opt)
	if not IsValid(mp) then return end
	opt = opt or {}
	if mdl then mp:SetModel(mdl) end
	local ent = mp.Entity
	if not IsValid(ent) then return end
	mp:SetAnimated(true)
	HS2_PreviewIdle(ent, opt.prefer)
	ent:SetupBones()
	mp.hs2Opt = opt
	mp.hs2Frames = 0
	Fit(mp, ent, opt)

	local ac = opt.light or Color(150, 170, 230)
	mp:SetAmbientLight(Color(52, 50, 64))
	mp:SetDirectionalLight(BOX_FRONT, Color(255, 238, 220))
	mp:SetDirectionalLight(BOX_TOP, Color(190, 190, 200))
	mp:SetDirectionalLight(BOX_RIGHT, Color(ac.r, ac.g, ac.b))
	mp:SetDirectionalLight(BOX_LEFT, Color(ac.r * 0.5, ac.g * 0.5, ac.b * 0.5))
	mp:SetDirectionalLight(BOX_BACK, Color(ac.r * 0.7, ac.g * 0.7, ac.b * 0.7))
	mp:SetDirectionalLight(BOX_BOTTOM, Color(18, 16, 22))

	if opt.noLayout then return end
	mp.yaw = mp.yaw or opt.yaw or 20
	mp.hs2W, mp.hs2H = mp:GetWide(), mp:GetTall()
	mp.LayoutEntity = function(s, e)
		s.hs2Frames = (s.hs2Frames or 0) + 1
		-- панель докнулась позже или кости встали в позу анимации (2-й кадр) — перестроить камеру
		if s:GetWide() ~= s.hs2W or s:GetTall() ~= s.hs2H or s.hs2Frames == 3 then
			s.hs2W, s.hs2H = s:GetWide(), s:GetTall()
			Fit(s, e, s.hs2Opt or {})
		end
		if s.drag then
			s.yaw = s.yawStart + (gui.MousePos() - s.dragX) * 0.6
		elseif (opt.spin or 0) ~= 0 then
			s.yaw = (s.yaw or 0) + opt.spin * FrameTime()
		end
		local sway = (opt.sway ~= false) and math.sin(RealTime() * 0.8) * 6 or 0
		e:SetAngles(Angle(0, (s.yaw or 0) + sway, 0))
		s:RunAnimation()
		if e:GetCycle() >= 0.99 then e:SetCycle(0) end
	end
	if opt.drag then
		mp.OnMousePressed = function(s, code)
			if code ~= MOUSE_LEFT then return end
			s.drag, s.dragX, s.yawStart = true, gui.MousePos(), s.yaw or 0
			s:MouseCapture(true)
		end
		mp.OnMouseReleased = function(s)
			s.drag = false
			s:MouseCapture(false)
		end
	end
end
