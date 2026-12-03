if SERVER then AddCSLuaFile() end
HalloweenKnifeArsenal = HalloweenKnifeArsenal or {}
local A = HalloweenKnifeArsenal
A.Definitions = {}
A.Definitions.hatchet = {name="Hatchet", model="models/halloween/weapons/sk_weapon_hatchet_v60.mdl", reach=48, executions={[1]={},[3]={},[4]={}}, attacks={}}
table.insert(A.Definitions.hatchet.executions[1], {name="Bone Check", id="sck_wpn_hatchet_02", killer="hk59_k_sck_hatchet_02", victim="hk59_h_sck_hatchet_02", duration=17.4667304, scene="SCK_WPN_Hatchet_02"})
table.insert(A.Definitions.hatchet.executions[1], {name="Exsanguination", id="sck_wpn_hatchet_03", killer="hk59_k_sck_hatchet_03", victim="hk59_h_sck_hatchet_03", duration=11.9667587, scene="SCK_WPN_Hatchet_03"})
table.insert(A.Definitions.hatchet.executions[1], {name="Head Splitter", id="sck_wpn_hatchet_04", killer="hk59_k_sck_hatchet_04", victim="hk59_h_sck_hatchet_04", duration=9.5001163, scene="SCK_WPN_Hatchet_04"})
table.insert(A.Definitions.hatchet.executions[1], {name="Jaw Drop", id="sck_wpn_hatchet_05", killer="hk59_k_sck_hatchet_05", victim="hk59_h_sck_hatchet_05", duration=18.9833480, scene="SCK_WPN_Hatchet_05"})
table.insert(A.Definitions.hatchet.executions[3], {name="Prostrate", id="sck_wpn_hatchet_bl_01", killer="hk59_k_sck_hatchet_bl_01", victim="hk59_h_sck_hatchet_bl_01", duration=12.4833551, scene="SCK_WPN_Hatchet_BL_01"})
table.insert(A.Definitions.hatchet.executions[3], {name="Hatchet to the Face", id="sck_wpn_hatchet_bl_02", killer="hk59_k_sck_hatchet_bl_02", victim="hk59_h_sck_hatchet_bl_02", duration=19.9000545, scene="SCK_WPN_Hatchet_BL_02"})
table.insert(A.Definitions.hatchet.executions[3], {name="Gutted", id="sck_wpn_hatchet_bl_03", killer="hk59_k_sck_hatchet_bl_03", victim="hk59_h_sck_hatchet_bl_03", duration=16.9667324, scene="SCK_WPN_Hatchet_BL_03"})
table.insert(A.Definitions.hatchet.executions[4], {name="Catch and Release", id="sck_wpn_hatchet_stealth_01", killer="hk59_k_sck_wpn_hatchet_stealth_01", victim="hk59_h_sck_wpn_hatchet_stealth_01", duration=14.4833524, scene="SCK_WPN_Hatchet_Stealth_01"})
table.insert(A.Definitions.hatchet.executions[4], {name="No Escape", id="sck_wpn_hatchet_stealth_02", killer="hk59_k_sck_hatchet_01", victim="hk59_h_sck_hatchet_01", duration=14.4667429, scene="SCK_WPN_Hatchet_Stealth_02"})
A.Definitions.hatchet.attacks[1] = {sequence="hk61_hatchet_attack_1",blendIn=0.14285714,duration=1.66666667,impact=0.46939262,damage=35,heavy=false,stun=.5,chainAt=1.08333333}
A.Definitions.hatchet.attacks[2] = {sequence="hk61_hatchet_attack_2",blendIn=0.36363636,duration=2.45454545,impact=0.90286959,damage=35,heavy=false,stun=.5,chainAt=1.59545455}
A.Definitions.hatchet.attacks[3] = {sequence="hk61_hatchet_attack_3",blendIn=0.36363636,duration=2.27272727,impact=0.65812564,damage=35,heavy=false,stun=.5}
A.Definitions.hatchet.attacks[4] = {sequence="hk61_hatchet_attack_4",blendIn=0.13,duration=4.08996720,impact=1.11227713,damage=50,heavy=true,stun=.5}
A.Definitions.hatchet.attacks[5] = {sequence="hk59_k_1hmelee_throw_01",duration=1.2335526,impact=.45,damage=65,throw=true,heavy=true}
A.Definitions.axe = {name="Axe", model="models/halloween/weapons/sk_weapon_axewood_01_v60.mdl", reach=62, executions={[1]={},[3]={},[4]={}}, attacks={}}
table.insert(A.Definitions.axe.executions[1], {name="Excavator", id="sck_wpn_axe_01", killer="hk59_k_sck_axe_01", victim="hk59_h_sck_axe_01", duration=23.7833442, scene="SCK_WPN_Axe_01"})
table.insert(A.Definitions.axe.executions[1], {name="Overkill", id="sck_wpn_axe_02", killer="hk59_k_sck_axe_02", victim="hk59_h_sck_axe_02", duration=19.9667226, scene="SCK_WPN_Axe_02"})
table.insert(A.Definitions.axe.executions[3], {name="Spinal Tab", id="sck_wpn_axe_01", killer="hk59_k_sck_axe_01", victim="hk59_h_sck_axe_01", duration=23.7833442, scene="SCK_WPN_Axe_01"})
table.insert(A.Definitions.axe.executions[3], {name="Lung Puncturer", id="sck_wpn_axe_bl_02", killer="hk59_k_sck_axe_bl_02", victim="hk59_h_sck_axe_bl_02", duration=20.8000543, scene="SCK_WPN_Axe_BL_02"})
table.insert(A.Definitions.axe.executions[4], {name="Next in Line", id="sck_wpn_axe_stealth_01", killer="hk59_k_sck_axe_stealth_01", victim="hk59_h_sck_axe_stealth_01", duration=11.9000234, scene="SCK_WPN_Axe_Stealth_01"})
table.insert(A.Definitions.axe.executions[4], {name="Scapula Skewer", id="sck_wpn_axe_stealth_02", killer="hk59_k_sck_axe_stealth_02", victim="hk59_h_sck_axe_stealth_02", duration=23.9667134, scene="SCK_WPN_Axe_Stealth_02"})
A.Definitions.axe.attacks[1] = {sequence="hk61_axe_attack_1",blendIn=0.1,duration=1.76000000,impact=0.93333334,damage=35,heavy=false,stun=.5,chainAt=1.31333334}
A.Definitions.axe.attacks[2] = {sequence="hk61_axe_attack_2",blendIn=0.2,duration=2.25000000,impact=1.09645660,damage=35,heavy=false,stun=.5,chainAt=1.47645660}
A.Definitions.axe.attacks[3] = {sequence="hk61_axe_attack_3",blendIn=0.3,duration=2.00000000,impact=1.18304200,damage=35,heavy=false,stun=.5}
A.Definitions.axe.attacks[4] = {sequence="hk61_axe_attack_4",blendIn=0.15,duration=3.73340710,impact=0.97135249,damage=55,heavy=true,stun=.5}
A.Definitions.pickaxe = {name="Pickaxe", model="models/halloween/weapons/sk_weapon_pickaxe_01_v60.mdl", reach=62, executions={[1]={},[3]={},[4]={}}, attacks={}}
table.insert(A.Definitions.pickaxe.executions[1], {name="Drop and Pop", id="sck_wpn_pickaxe_01", killer="hk59_k_sck_pickaxe_01", victim="hk59_h_sck_pickaxe_01", duration=17.7667283, scene="SCK_WPN_PickAxe_01"})
table.insert(A.Definitions.pickaxe.executions[1], {name="Can Opener", id="sck_wpn_pickaxe_02", killer="hk59_k_sck_pickaxe_02", victim="hk59_h_sck_pickaxe_02", duration=13.0667513, scene="SCK_WPN_PickAxe_02"})
table.insert(A.Definitions.pickaxe.executions[1], {name="Skull Miner", id="sck_wpn_pickaxe_03", killer="hk59_k_sck_pickaxe_03", victim="hk59_h_sck_pickaxe_03", duration=11.3333581, scene="SCK_WPN_PickAxe_03"})
table.insert(A.Definitions.pickaxe.executions[1], {name="Deep Dig", id="sck_wpn_pickaxe_04", killer="hk59_k_sck_pickaxe_04", victim="hk59_h_sck_pickaxe_04", duration=13.8166860, scene="SCK_WPN_Pickaxe_04"})
table.insert(A.Definitions.pickaxe.executions[3], {name="Soul Miner", id="sck_wpn_pickaxe_bl_01", killer="hk59_k_sck_pickaxe_bl_01", victim="hk59_h_sck_pickaxe_bl_01", duration=19.8667226, scene="SCK_WPN_PickAxe_BL_01"})
table.insert(A.Definitions.pickaxe.executions[3], {name="Beatdown", id="sck_wpn_pickaxe_bl_02", killer="hk59_k_sck_pickaxe_bl_02", victim="hk59_h_sck_pickaxe_bl_02", duration=13.9833528, scene="SCK_WPN_PickAxe_BL_02"})
table.insert(A.Definitions.pickaxe.executions[4], {name="Punctured", id="sck_wpn_pickaxe_stealth_01", killer="hk59_k_sck_pickaxe_stealth_01", victim="hk59_h_sck_pickaxe_stealth_01", duration=10.9667671, scene="SCK_WPN_PickAxe_Stealth_01"})
table.insert(A.Definitions.pickaxe.executions[4], {name="Fake Out", id="sck_wpn_pickaxe_stealth_02", killer="hk59_k_sck_pickaxe_stealth_02", victim="hk59_h_sck_pickaxe_stealth_02", duration=11.5333577, scene="SCK_WPN_PickAxe_Stealth_02"})
A.Definitions.pickaxe.attacks[1] = {sequence="hk61_pickaxe_attack_1",blendIn=0.15,duration=1.76000000,impact=0.93333334,damage=35,heavy=false,stun=.5,chainAt=1.31333334}
A.Definitions.pickaxe.attacks[2] = {sequence="hk61_pickaxe_attack_2",blendIn=0.2,duration=2.25000000,impact=1.09645660,damage=35,heavy=false,stun=.5,chainAt=1.47645660}
A.Definitions.pickaxe.attacks[3] = {sequence="hk61_pickaxe_attack_3",blendIn=0.3,duration=2.00000000,impact=1.37894100,damage=35,heavy=false,stun=.5}
A.Definitions.pickaxe.attacks[4] = {sequence="hk61_pickaxe_attack_4",blendIn=0.15,duration=3.73340710,impact=0.97135249,damage=55,heavy=true,stun=.5}
A.Definitions.pitchfork = {name="Pitchfork", model="models/halloween/weapons/sk_weapon_pitchfork_01_v60.mdl", reach=85, executions={[1]={},[3]={},[4]={}}, attacks={}}
table.insert(A.Definitions.pitchfork.executions[1], {name="Pitchfork Execution", id="sck_wpn_pitchfork_02", killer="hk59_k_sck_pitchfork_02", victim="hk59_h_sck_pitchfork_02", duration=16.8667322, scene="SCK_WPN_Pitchfork_02"})
table.insert(A.Definitions.pitchfork.executions[3], {name="Achilles Heel", id="sck_wpn_pitchfork_bl_01", killer="hk59_k_sck_pitchfork_bl_01", victim="hk59_h_sck_pitchfork_bl_01", duration=24.9667103, scene="SCK_WPN_Pitchfork_BL_01"})
table.insert(A.Definitions.pitchfork.executions[3], {name="Bloody Harvest", id="sck_wpn_pitchfork_bl_02", killer="hk59_k_sck_pitchfork_bl_02", victim="hk59_h_sck_pitchfork_bl_02", duration=12.9667518, scene="SCK_WPN_Pitchfork_BL_02"})
table.insert(A.Definitions.pitchfork.executions[4], {name="Pitchfork Finisher", id="sck_wpn_pitchfork_stealth_01", killer="hk59_k_sck_wpn_pitchfork_stealth_01", victim="hk59_h_sck_wpn_pitchfork_stealth_01", duration=21.0000134, scene="SCK_WPN_Pitchfork_Stealth_01"})
A.Definitions.pitchfork.attacks[1] = {sequence="hk61_pitchfork_attack_1",blendIn=0.11111111,duration=1.66666667,impact=0.39923237,damage=35,heavy=false,stun=.5,chainAt=1.08333333}
A.Definitions.pitchfork.attacks[2] = {sequence="hk61_pitchfork_attack_2",blendIn=0.15,duration=1.83333300,impact=0.33250526,damage=35,heavy=false,stun=.5,chainAt=1.19166645}
A.Definitions.pitchfork.attacks[3] = {sequence="hk61_pitchfork_attack_3",blendIn=0.11111111,duration=2.77777778,impact=0.70578509,damage=35,heavy=false,stun=.5}
A.Definitions.pitchfork.attacks[4] = {sequence="hk61_pitchfork_attack_4",blendIn=0.15,duration=2.30000000,impact=0.77135249,damage=55,heavy=true,stun=.5}
A.Definitions.pitchfork.attacks[5] = {sequence="hk59_k_pitchfork_aim_throw",duration=1.6501650,impact=.45,damage=65,throw=true,heavy=true}
-- Flight/playback tuning is explicit until original ability parameters are recovered.
A.Definitions.hatchet.aimSequence = "hk61_k_throw_aim_idle_01"
A.Definitions.pitchfork.aimSequence = "hk61_k_pitchfork_aim_idle"
A.Definitions.hatchet.throwSpeed = 720
A.Definitions.pitchfork.throwSpeed = 800
A.Definitions.hatchet.throwGravity = 440
A.Definitions.pitchfork.throwGravity = 400
A.Definitions.hatchet.attacks[5].duration = 1.6666667
A.Definitions.hatchet.attacks[5].impact = 0.3666667
A.Definitions.pitchfork.attacks[5].duration = 2.0833333
A.Definitions.pitchfork.attacks[5].impact = 0.8333333
-- r21: all Myers weapons share the same wider reach and quicker strike timing.
for _,def in pairs(A.Definitions) do
 if isnumber(def.reach) then def.reach=def.reach+12 end
 for _,attack in ipairs(def.attacks) do
  attack.duration=attack.duration*0.78
  attack.impact=attack.impact*0.78
  if attack.chainAt then attack.chainAt=attack.chainAt*0.78 end
 end
end
-- Sampled from each authored socket at the forward release frame, root XY removed.
A.Definitions.hatchet.throwOrigin = Vector(33.8087, -10.532, 70.0541)
A.Definitions.pitchfork.throwOrigin = Vector(30.849, 15.5897, 66.6658)
-- Source root curves, monotonically accumulated and bounded per weapon/attack.
A.RootMotion = {}
A.RootMotion["hk61_hatchet_attack_1"] = {0.00000,0.02470,0.04987,0.07830,0.10937,0.14835,0.18843,0.23033,0.26875,0.30368,0.33539,0.36516,0.39066,0.41474,0.43353,0.45156,0.47021,0.48888,0.50773,0.52610,0.54304,0.55995,0.57683,0.59130,0.60336,0.61331,0.62200,0.63059,0.63916,0.64549,0.65151,0.65593,0.66018,0.66313,0.66581,0.66767,0.66925,0.67036,0.67115,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67160,0.67746,0.68409,0.69176,0.69950,0.70771,0.71593,0.72416,0.73223,0.74003,0.74748,0.75458,0.76124,0.76764,0.77367,0.77958,0.78533,0.79106,0.79681,0.80258,0.80841,0.81427,0.82021,0.82628,0.83255,0.83926,0.84641,0.85448,0.86310,0.87304,0.88343,0.89500,0.90674,0.91891,0.93100,0.94256,0.95376,0.96387,0.97328,0.98150,0.98871,0.99493,1.00000}
A.RootMotion["hk61_hatchet_attack_2"] = {0.00000,0.00343,0.00733,0.01308,0.01970,0.02762,0.03653,0.04608,0.05621,0.06647,0.07645,0.08618,0.09496,0.10308,0.11026,0.11658,0.12238,0.12772,0.13297,0.13840,0.14394,0.14987,0.15598,0.16232,0.16886,0.17552,0.18245,0.18945,0.19684,0.20429,0.21199,0.21974,0.22756,0.23543,0.24331,0.25175,0.26038,0.27083,0.28193,0.29510,0.30908,0.32409,0.33893,0.35368,0.36654,0.37900,0.39014,0.40099,0.41099,0.42073,0.43017,0.44044,0.45115,0.46503,0.47977,0.50002,0.52140,0.54608,0.57077,0.59547,0.62072,0.64625,0.66850,0.68991,0.70682,0.72242,0.73441,0.74419,0.75146,0.75630,0.75995,0.76191,0.76358,0.76485,0.76623,0.76793,0.76992,0.77225,0.77485,0.77759,0.78039,0.78320,0.78590,0.78857,0.79113,0.79367,0.79618,0.79874,0.80130,0.80395,0.80660,0.80925,0.81186,0.81436,0.81670,0.81887,0.82076,0.82253,0.82396,0.82533,0.82647,0.82757,0.82861,0.82967,0.83075,0.83190,0.83306,0.83425,0.83542,0.83653,0.83757,0.83847,0.83927,0.83999,0.84068,0.84136,0.84223,0.84317,0.84448,0.84595,0.84776,0.84993,0.85243,0.85584,0.85958,0.86400,0.86856,0.87369,0.87913,0.88523,0.89153,0.89802,0.90462,0.91127,0.91781,0.92430,0.93053,0.93681,0.94317,0.94949,0.95579,0.96169,0.96745,0.97333,0.97931,0.98586,0.99268,1.00000}
A.RootMotion["hk61_hatchet_attack_3"] = {0.00000,0.01412,0.02736,0.03720,0.04617,0.05390,0.06023,0.06568,0.06949,0.07291,0.07486,0.07664,0.07786,0.07915,0.08051,0.08289,0.08586,0.09166,0.09841,0.11497,0.13278,0.15451,0.17778,0.20295,0.22885,0.25514,0.28259,0.31033,0.33965,0.36788,0.39303,0.41648,0.43799,0.45850,0.47853,0.49338,0.50722,0.51823,0.52844,0.53664,0.54350,0.54894,0.55261,0.55548,0.55881,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56185,0.56282,0.57206,0.58348,0.59535,0.60873,0.62312,0.63884,0.65628,0.67471,0.69412,0.71372,0.73332,0.75278,0.77179,0.79026,0.80805,0.82477,0.84091,0.85551,0.86975,0.88234,0.89455,0.90570,0.91645,0.92675,0.93686,0.94688,0.95710,0.96738,0.97808,0.98889,1.00000}
A.RootMotion["hk61_hatchet_attack_4"] = {0.00000,0.00644,0.01242,0.01801,0.02359,0.02927,0.03523,0.04160,0.04878,0.05684,0.06535,0.07428,0.08332,0.09333,0.10386,0.11392,0.12276,0.13022,0.13634,0.14113,0.14460,0.14724,0.14939,0.15126,0.15267,0.15364,0.15457,0.15537,0.15601,0.15644,0.15681,0.15722,0.15767,0.15808,0.15848,0.15869,0.15869,0.15876,0.15894,0.15933,0.16000,0.16102,0.16246,0.16442,0.16843,0.17298,0.17780,0.18288,0.18825,0.19389,0.19981,0.20601,0.21249,0.21926,0.22631,0.23364,0.24126,0.24917,0.25738,0.26647,0.27731,0.28837,0.29965,0.31118,0.32298,0.33508,0.34749,0.36018,0.37303,0.38598,0.39899,0.41203,0.42510,0.43816,0.45119,0.45511,0.45511,0.46273,0.47055,0.47856,0.48673,0.49505,0.50348,0.51199,0.52057,0.52920,0.53784,0.54646,0.55505,0.56358,0.57202,0.58036,0.58855,0.59659,0.60442,0.61204,0.61946,0.62675,0.63392,0.64103,0.64811,0.65523,0.66238,0.66964,0.67703,0.68459,0.69239,0.70044,0.70878,0.71744,0.72630,0.73537,0.74458,0.75385,0.76316,0.77240,0.78158,0.79061,0.79941,0.80800,0.81622,0.82413,0.83157,0.83855,0.84500,0.85086,0.85607,0.86058,0.86435,0.86748,0.87012,0.87230,0.87406,0.87544,0.87647,0.87719,0.87765,0.87788,0.87791,0.87791,0.87791,0.87791,0.87791,0.87791,0.87791,0.87791,0.87791,0.87791,0.87791,0.87791,0.87791,0.87805,0.87936,0.88100,0.88282,0.88468,0.88662,0.88859,0.89060,0.89265,0.89473,0.89683,0.89896,0.90111,0.90326,0.90542,0.90758,0.90974,0.91188,0.91401,0.91612,0.91820,0.92025,0.92226,0.92423,0.92616,0.92803,0.92985,0.93160,0.93329,0.93490,0.93644,0.93792,0.93933,0.94068,0.94198,0.94322,0.94442,0.94556,0.94667,0.94774,0.94877,0.94977,0.95075,0.95170,0.95263,0.95354,0.95445,0.95534,0.95623,0.95711,0.95800,0.95889,0.95979,0.96071,0.96164,0.96259,0.96356,0.96457,0.96562,0.96677,0.96800,0.96931,0.97068,0.97211,0.97358,0.97509,0.97662,0.97816,0.97969,0.98121,0.98271,0.98417,0.98559,0.98696,0.98825,0.98946,0.99058,0.99161,0.99254,0.99341,0.99419,0.99490,0.99555,0.99613,0.99666,0.99714,0.99758,0.99797,0.99833,0.99866,0.99895,0.99923,0.99950,0.99976,1.00000}
A.RootMotion["hk61_axe_attack_1"] = {0.00000,0.01838,0.03853,0.06050,0.08332,0.10691,0.13116,0.15593,0.18118,0.20682,0.23281,0.25904,0.28541,0.31183,0.33811,0.36404,0.38940,0.41426,0.43965,0.46637,0.49485,0.52582,0.56036,0.60117,0.64783,0.69758,0.74695,0.79301,0.83287,0.86619,0.89528,0.92006,0.94055,0.95664,0.96928,0.97895,0.98614,0.99144,0.99557,0.99867,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000}
A.RootMotion["hk61_axe_attack_2"] = {0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00078,0.01748,0.03691,0.05851,0.08170,0.10625,0.13164,0.15746,0.18326,0.20869,0.23322,0.25671,0.27893,0.29981,0.31931,0.33738,0.35434,0.37040,0.38590,0.40115,0.41704,0.43602,0.45830,0.48369,0.51175,0.54072,0.56890,0.59481,0.61699,0.63499,0.64972,0.66078,0.66754,0.67040,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67725,0.68622,0.69491,0.70335,0.71158,0.71963,0.72752,0.73530,0.74293,0.75054,0.75812,0.76580,0.77361,0.78170,0.79009,0.79891,0.80824,0.81825,0.82897,0.84040,0.85247,0.86512,0.87823,0.89151,0.90473,0.91761,0.92990,0.94123,0.95151,0.96059,0.96840,0.97478,0.97980,0.98376,0.98685,0.98934,0.99150,0.99351,0.99553,0.99767,1.00000}
A.RootMotion["hk61_axe_attack_3"] = {0.00000,0.00264,0.00674,0.01129,0.01706,0.02375,0.03091,0.03823,0.04539,0.05199,0.05772,0.06240,0.06642,0.07050,0.07524,0.08146,0.08937,0.09887,0.10967,0.12163,0.13476,0.14817,0.16111,0.17348,0.18510,0.19592,0.20592,0.21508,0.22340,0.23096,0.23784,0.24422,0.25035,0.25627,0.26227,0.26851,0.27513,0.28224,0.29002,0.29845,0.30778,0.31815,0.32960,0.34240,0.35688,0.37297,0.39068,0.40988,0.43129,0.46017,0.49835,0.54377,0.59402,0.64512,0.69400,0.73790,0.77426,0.80192,0.82095,0.83352,0.84000,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84891,0.86051,0.87196,0.88313,0.89390,0.90412,0.91380,0.92295,0.93157,0.93962,0.94715,0.95420,0.96079,0.96680,0.97232,0.97733,0.98185,0.98573,0.98913,0.99208,0.99460,0.99670,0.99849,1.00000}
A.RootMotion["hk61_axe_attack_4"] = {0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.049571,0.118849,0.186727,0.243511,0.279935,0.302173,0.322962,0.342985,0.371868,0.413362,0.459243,0.500908,0.529408,0.547088,0.561700,0.572904,0.580657,0.585173,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.590667,0.601391,0.612170,0.622859,0.633314,0.643464,0.653201,0.662506,0.671356,0.679807,0.687856,0.695589,0.703092,0.710423,0.717638,0.724738,0.731810,0.738795,0.745694,0.752536,0.759263,0.765903,0.772429,0.778926,0.785431,0.792035,0.798770,0.805801,0.813192,0.820946,0.829192,0.837832,0.846867,0.856197,0.865692,0.875252,0.884714,0.893979,0.902882,0.911358,0.919401,0.926873,0.933826,0.940262,0.946180,0.951654,0.956684,0.961271,0.965413,0.969186,0.972662,0.975769,0.978580,0.981096,0.983389,0.985386,0.987223,0.988868,0.990349,0.991707,0.992941,0.994052,0.995080,0.995985,0.996808,0.997507,0.998124,0.998659,0.999070,0.999399,0.999646,0.999852,0.999951,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000}
A.RootMotion["hk61_pickaxe_attack_1"] = {0.00000,0.01838,0.03853,0.06050,0.08332,0.10691,0.13116,0.15593,0.18118,0.20682,0.23281,0.25904,0.28541,0.31183,0.33811,0.36404,0.38940,0.41426,0.43965,0.46637,0.49485,0.52582,0.56036,0.60117,0.64783,0.69758,0.74695,0.79301,0.83287,0.86619,0.89528,0.92006,0.94055,0.95664,0.96928,0.97895,0.98614,0.99144,0.99557,0.99867,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000}
A.RootMotion["hk61_pickaxe_attack_2"] = {0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00078,0.01748,0.03691,0.05851,0.08170,0.10625,0.13164,0.15746,0.18326,0.20869,0.23322,0.25671,0.27893,0.29981,0.31931,0.33738,0.35434,0.37040,0.38590,0.40115,0.41704,0.43602,0.45830,0.48369,0.51175,0.54072,0.56890,0.59481,0.61699,0.63499,0.64972,0.66078,0.66754,0.67040,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67053,0.67725,0.68622,0.69491,0.70335,0.71158,0.71963,0.72752,0.73530,0.74293,0.75054,0.75812,0.76580,0.77361,0.78170,0.79009,0.79891,0.80824,0.81825,0.82897,0.84040,0.85247,0.86512,0.87823,0.89151,0.90473,0.91761,0.92990,0.94123,0.95151,0.96059,0.96840,0.97478,0.97980,0.98376,0.98685,0.98934,0.99150,0.99351,0.99553,0.99767,1.00000}
A.RootMotion["hk61_pickaxe_attack_3"] = {0.00000,0.00264,0.00674,0.01129,0.01706,0.02375,0.03091,0.03823,0.04539,0.05199,0.05772,0.06240,0.06642,0.07050,0.07524,0.08146,0.08937,0.09887,0.10967,0.12163,0.13476,0.14817,0.16111,0.17348,0.18510,0.19592,0.20592,0.21508,0.22340,0.23096,0.23784,0.24422,0.25035,0.25627,0.26227,0.26851,0.27513,0.28224,0.29002,0.29845,0.30778,0.31815,0.32960,0.34240,0.35688,0.37297,0.39068,0.40988,0.43129,0.46017,0.49835,0.54377,0.59402,0.64512,0.69400,0.73790,0.77426,0.80192,0.82095,0.83352,0.84000,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84063,0.84891,0.86051,0.87196,0.88313,0.89390,0.90412,0.91380,0.92295,0.93157,0.93962,0.94715,0.95420,0.96079,0.96680,0.97232,0.97733,0.98185,0.98573,0.98913,0.99208,0.99460,0.99670,0.99849,1.00000}
A.RootMotion["hk61_pickaxe_attack_4"] = {0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.000000,0.049571,0.118849,0.186727,0.243511,0.279935,0.302173,0.322962,0.342985,0.371868,0.413362,0.459243,0.500908,0.529408,0.547088,0.561700,0.572904,0.580657,0.585173,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.586920,0.590667,0.601391,0.612170,0.622859,0.633314,0.643464,0.653201,0.662506,0.671356,0.679807,0.687856,0.695589,0.703092,0.710423,0.717638,0.724738,0.731810,0.738795,0.745694,0.752536,0.759263,0.765903,0.772429,0.778926,0.785431,0.792035,0.798770,0.805801,0.813192,0.820946,0.829192,0.837832,0.846867,0.856197,0.865692,0.875252,0.884714,0.893979,0.902882,0.911358,0.919401,0.926873,0.933826,0.940262,0.946180,0.951654,0.956684,0.961271,0.965413,0.969186,0.972662,0.975769,0.978580,0.981096,0.983389,0.985386,0.987223,0.988868,0.990349,0.991707,0.992941,0.994052,0.995080,0.995985,0.996808,0.997507,0.998124,0.998659,0.999070,0.999399,0.999646,0.999852,0.999951,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000,1.000000}
A.RootMotion["hk61_pitchfork_attack_1"] = {0.00000,0.00000,0.00024,0.00051,0.00077,0.00104,0.00131,0.00157,0.00184,0.00211,0.00293,0.00909,0.01856,0.03079,0.04523,0.06165,0.07956,0.09863,0.11849,0.13865,0.16578,0.22712,0.33323,0.45127,0.59107,0.74297,0.85470,0.90090,0.91175,0.92019,0.92966,0.93970,0.94988,0.95988,0.96952,0.97815,0.98577,0.99210,0.99665,0.99916,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000}
A.RootMotion["hk61_pitchfork_attack_2"] = {0.00000,0.00005,0.00047,0.00160,0.00376,0.00736,0.01270,0.02018,0.03008,0.04284,0.05873,0.07815,0.10145,0.12956,0.16777,0.21869,0.27951,0.34745,0.41959,0.49313,0.56527,0.63319,0.69404,0.74500,0.78326,0.80873,0.83097,0.85708,0.88494,0.91236,0.93719,0.95730,0.97048,0.97626,0.97834,0.98004,0.98140,0.98251,0.98336,0.98400,0.98447,0.98481,0.98507,0.98528,0.98549,0.98573,0.98602,0.98634,0.98665,0.98697,0.98729,0.98760,0.98792,0.98824,0.98856,0.98887,0.98919,0.98949,0.98982,0.99015,0.99043,0.99076,0.99108,0.99136,0.99164,0.99192,0.99226,0.99257,0.99286,0.99314,0.99342,0.99370,0.99398,0.99426,0.99452,0.99477,0.99503,0.99529,0.99554,0.99578,0.99603,0.99626,0.99649,0.99672,0.99694,0.99715,0.99736,0.99756,0.99775,0.99794,0.99812,0.99829,0.99846,0.99862,0.99877,0.99891,0.99905,0.99917,0.99929,0.99940,0.99950,0.99960,0.99968,0.99976,0.99982,0.99988,0.99993,0.99996,0.99998,1.00000,1.00000}
A.RootMotion["hk61_pitchfork_attack_3"] = {0.00000,0.00115,0.00419,0.00884,0.01487,0.02202,0.03004,0.03868,0.04768,0.05681,0.06580,0.07435,0.08217,0.08903,0.09469,0.09919,0.10281,0.10579,0.10821,0.11014,0.11168,0.11292,0.11395,0.11488,0.11577,0.11675,0.11789,0.11927,0.12098,0.12311,0.12576,0.12898,0.13300,0.13781,0.14350,0.15015,0.15786,0.16953,0.18935,0.21905,0.25678,0.30062,0.34881,0.39905,0.44923,0.49744,0.54182,0.58047,0.61151,0.63305,0.64459,0.65022,0.65541,0.66002,0.66429,0.66821,0.67182,0.67515,0.67822,0.68108,0.68382,0.68642,0.68895,0.69144,0.69393,0.69648,0.69911,0.70187,0.70481,0.70795,0.71134,0.71501,0.71901,0.72340,0.72822,0.73351,0.73922,0.74527,0.75165,0.75831,0.76524,0.77240,0.77979,0.78736,0.79514,0.80305,0.81108,0.81921,0.82741,0.83567,0.84396,0.85224,0.86051,0.86874,0.87689,0.88494,0.89289,0.90069,0.90832,0.91576,0.92301,0.93002,0.93676,0.94325,0.94938,0.95518,0.96064,0.96558,0.96993,0.97367,0.97686,0.97955,0.98181,0.98364,0.98513,0.98631,0.98725,0.98802,0.98865,0.98920,0.98974,0.99031,0.99093,0.99170,0.99264,0.99361,0.99451,0.99528,0.99598,0.99658,0.99709,0.99753,0.99790,0.99823,0.99850,0.99872,0.99889,0.99903,0.99916,0.99927,0.99937,0.99947,0.99955,0.99963,0.99971,0.99977,0.99982,0.99988,0.99991,0.99994,0.99996,0.99998,0.99999,0.99999,0.99999,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000,1.00000}
A.RootMotion["hk61_pitchfork_attack_4"] = {0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.00000,0.02427,0.09915,0.18190,0.26044,0.32315,0.36300,0.38928,0.41400,0.44056,0.47889,0.52997,0.58373,0.62965,0.66045,0.68068,0.69711,0.70941,0.71763,0.72211,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.72347,0.73502,0.74792,0.76079,0.77346,0.78579,0.79769,0.80908,0.81993,0.83027,0.84013,0.84956,0.85868,0.86755,0.87626,0.88484,0.89333,0.90175,0.91007,0.91830,0.92642,0.93443,0.94230,0.95011,0.95791,0.96579,0.97381,0.98213,0.99085,1.00000}
A.Definitions.hatchet.attacks[1].lungeDistance = 22
A.Definitions.hatchet.attacks[2].lungeDistance = 25
A.Definitions.hatchet.attacks[3].lungeDistance = 18
A.Definitions.hatchet.attacks[4].lungeDistance = 15
A.Definitions.axe.attacks[1].lungeDistance = 30
A.Definitions.axe.attacks[2].lungeDistance = 26
A.Definitions.axe.attacks[3].lungeDistance = 24
A.Definitions.axe.attacks[4].lungeDistance = 32
A.Definitions.pickaxe.attacks[1].lungeDistance = 25
A.Definitions.pickaxe.attacks[2].lungeDistance = 23
A.Definitions.pickaxe.attacks[3].lungeDistance = 21
A.Definitions.pickaxe.attacks[4].lungeDistance = 28
A.Definitions.pitchfork.attacks[1].lungeDistance = 15
A.Definitions.pitchfork.attacks[2].lungeDistance = 20
A.Definitions.pitchfork.attacks[3].lungeDistance = 27
A.Definitions.pitchfork.attacks[4].lungeDistance = 24
A.Definitions.hatchet.aimEnterSequence = "hk61src_k_throw_aim_enter"
A.Definitions.hatchet.aimEnterDuration = 1
A.Definitions.pitchfork.aimEnterSequence = "hk61src_k_pitchfork_aim_enter"
A.Definitions.pitchfork.aimEnterDuration = 1.1666666
function A.Get(weapon)
 if not IsValid(weapon) then return end
 return A.Definitions[weapon:GetNW2String("HK.WeaponType", "knife")]
end
function A.Pool(weapon, category)
 local def = A.Get(weapon)
 return category ~= 2 and def and def.executions[category] or HalloweenKnifeExecutions[category]
end

local A = HalloweenKnifeArsenal
if SERVER then
 util.AddNetworkString("myers/arsenal/select")
 net.Receive("myers/arsenal/select", function(_, player)
  local key = net.ReadString()
  local weapon = player:GetActiveWeapon()
  if key ~= "knife" and not A.Definitions[key] then return end
  if not IsValid(weapon) or weapon:GetClass() ~= "weapon_halloween_knife" then return end
  if IsValid(player:GetNW2Entity("HK.ActionWeapon")) or player:GetNW2Bool("HK.Shape") or weapon:GetSwingFinished() > CurTime() or weapon:GetThrowAiming() then return end
  if CurTime() < (weapon.HKSelectUntil or 0) then return end
  weapon.HKSelectUntil = CurTime() + .3
  weapon:SetNW2String("HK.WeaponType", key)
  weapon:SetModel(A.Definitions[key] and A.Definitions[key].model or "models/halloween/w_knife.mdl")
 end)
 function A.Throw(weapon, player)
  if not IsValid(player) or not player:Alive() or player:GetActiveWeapon() ~= weapon then return end
  local def = A.Get(weapon)
  if not def or not def.attacks[5] then return end
  local projectile = ents.Create("prop_dynamic_override")
  if not IsValid(projectile) then return end
  projectile:SetModel(def.model)
  local position = LocalToWorld(def.throwOrigin, angle_zero, player:GetPos(), Angle(0, weapon:GetBodyYaw(), 0))
  local launch = util.TraceHull({start=player:GetShootPos(), endpos=position,
   mins=Vector(-2,-2,-2), maxs=Vector(2,2,2), filter={player,weapon,projectile}, mask=MASK_SHOT})
  if launch.Hit then position = launch.HitPos + launch.HitNormal * 2 end
  projectile:SetPos(position)
  projectile:SetOwner(player)
  projectile:SetNW2String("HK.ProjectileType", weapon:GetNW2String("HK.WeaponType"))
  projectile:SetNW2Float("HK.LaunchedAt", CurTime())
  projectile:Spawn()
  projectile:SetSolid(SOLID_NONE)
  projectile.HKThrownWeapon = true
  local aim = util.TraceLine({start=player:GetShootPos(), endpos=player:GetShootPos()+player:GetAimVector()*4096,
   filter={player,weapon,projectile}, mask=MASK_SHOT})
  local velocity = (aim.HitPos-position):GetNormalized() * def.throwSpeed
  local launchedAt = CurTime()
  local isHatchet = def == A.Definitions.hatchet
  local pivot = isHatchet and projectile:OBBCenter() or vector_origin
  local previousTime = launchedAt
  local expires = launchedAt + 3
  local id = "myers/arsenal/projectile/" .. projectile:EntIndex()
  timer.Create(id, .02, 0, function()
   if not IsValid(projectile) then timer.Remove(id) return end
   if CurTime() >= expires then projectile:Remove() timer.Remove(id) return end
   local dt = math.Clamp(CurTime() - previousTime, 0, 0.05)
   previousTime = CurTime()
   local nextPosition = position + velocity * dt
   local trace = util.TraceHull({start=position, endpos=nextPosition,
    mins=Vector(-2,-2,-2), maxs=Vector(2,2,2), filter={player,weapon,projectile}, mask=MASK_SHOT})
   local angle = velocity:Angle()
   if isHatchet then
    local spinAxis = angle:Right()
    angle:RotateAroundAxis(angle:Up(), 90)
    angle:RotateAroundAxis(spinAxis, -(CurTime() - launchedAt) * 720)
   else
    angle:RotateAroundAxis(angle:Right(), -90)
   end
   local center = trace.Hit and trace.HitPos or nextPosition
   local rotatedPivot = LocalToWorld(pivot, angle_zero, vector_origin, angle)
   projectile:SetPos(center - rotatedPivot)
   projectile:SetAngles(angle)
   if trace.Hit then
    timer.Remove(id)
    if IsValid(trace.Entity) and IsValid(player) and IsValid(weapon) then
     local damage = DamageInfo()
     damage:SetAttacker(player) damage:SetInflictor(weapon) damage:SetDamage(65)
     damage:SetDamageType(DMG_SLASH) damage:SetDamagePosition(trace.HitPos)
     damage:SetDamageForce(velocity * 2)
     HalloweenKnifeDealDamage(trace.Entity,damage)
     if trace.Entity:IsNPC() or trace.Entity:IsPlayer() or trace.Entity:IsNextBot() then
      HalloweenKnifeBlood.Emit(trace.Entity, 5, 1, trace.HitPos, trace.HitNormal)
     end
    end
    SafeRemoveEntityDelayed(projectile, 2)
    return
   end
   position = nextPosition
   velocity = velocity + Vector(0,0,-def.throwGravity) * dt
  end)
 end
else
 function A.Menu(weapon)
  if IsValid(A.Panel) or IsValid(LocalPlayer():GetNW2Entity("HK.ActionWeapon")) then return end
  local frame = vgui.Create("DFrame") A.Panel = frame
  frame:SetSize(380, 320) frame:Center() frame:SetTitle("") frame:MakePopup()
  frame:ShowCloseButton(true)

  -- r32: меню в стиле режима (тёмная бумага + золотая линия), а не стандартное окно GMod
  local INK, PAPER, GOLD = Color(16, 12, 22, 248), Color(238, 228, 204), Color(232, 196, 92)
  frame.Paint = function(s, w, h)
   draw.RoundedBox(10, 0, 0, w, h, INK)
   draw.RoundedBox(8, 3, 3, w - 6, h - 6, Color(30, 24, 40, 250))
   surface.SetDrawColor(GOLD.r, GOLD.g, GOLD.b, 200)
   surface.DrawRect(14, 40, w - 28, 2)
   draw.SimpleText(HS2_TR("ОРУЖИЕ: МАЙКЛ МАЙЕРС", "MICHAEL MYERS: ARSENAL", "ARSENAL: MICHAEL MYERS", "ARSENAL: MICHAEL MYERS"), "HS2_ScoreSmall", 16, 20, PAPER, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
   draw.SimpleText(HS2_TR("R — открыть / закрыть · Esc — закрыть", "R — open / close · Esc — close", "R — abrir / fechar · Esc — fechar", "R — abrir / cerrar · Esc — cerrar"), "HS2_ScoreSmall", w - 16, 20, Color(170, 162, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
  end

  hook.Run("myers/arsenal/menu-opened", weapon)
  local weaponNames = {
   knife = { "Нож", "Knife", "Faca", "Cuchillo" },
   hatchet = { "Топор", "Hatchet", "Machado", "Hacha" },
   axe = { "Топор", "Axe", "Machado", "Hacha" },
   pickaxe = { "Кирка", "Pickaxe", "Picareta", "Pico" },
   pitchfork = { "Вилы", "Pitchfork", "Garfo", "Horca" },
  }
  for i, key in ipairs({"knife", "hatchet", "axe", "pickaxe", "pitchfork"}) do
   local button = vgui.Create("DButton", frame)
   button:SetText("")
   button:SetPos(14, 52 + (i-1)*48) button:SetSize(352, 42)
   local def = A.Definitions[key]
   local n = weaponNames[key] or { "Кухонный нож", "Kitchen Knife", "Faca de cozinha", "Cuchillo de cocina" }
   local label = HS2_TR(n[1], n[2], n[3], n[4]) .. (def and def.attacks[5] and HS2_TR(" — ПКМ: прицел и бросок", " — RMB: aim and throw", " — M2: mirar e arremessar", " — clic der.: apuntar y lanzar") or "")
   button.Paint = function(s, w, h)
    local hov = s:IsHovered()
    draw.RoundedBox(8, 0, 0, w, h, hov and Color(52, 44, 74) or Color(34, 28, 48))
    surface.SetDrawColor(GOLD.r, GOLD.g, GOLD.b, hov and 240 or 150)
    surface.DrawRect(0, 0, 4, h)
    draw.SimpleText(label, "HS2_ScoreSmall", 16, h / 2, PAPER, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
   end
   button.DoClick = function()
    if HS2_PlayUISound then HS2_PlayUISound("click") end
    net.Start("myers/arsenal/select") net.WriteString(key) net.SendToServer() frame:Close()
   end
  end
 end
end

if CLIENT then
	local menuKey = CreateClientConVar("halloween_knife_weapon_menu_key", tostring(KEY_R), true, false,
		"Weapon selection menu key")
	local function activeWeapon()
		local player = LocalPlayer()
		if not IsValid(player) or not player:Alive() or player:IsTyping() then return end
		local weapon = player:GetActiveWeapon()
		if IsValid(weapon) and weapon:GetClass() == "weapon_halloween_knife" then return weapon end
	end
	local function toggleMenu()
		if IsValid(A.Panel) then A.Panel:Close() return end
		local weapon = activeWeapon()
		if weapon then A.Menu(weapon) end
	end
	hook.Add("PlayerBindPress", "myers/arsenal/open-menu", function(player, bind, pressed, code)
		if not pressed or code ~= menuKey:GetInt() or not activeWeapon() then return end
		if gui.IsGameUIVisible() or gui.IsConsoleVisible() then return end
		toggleMenu()
		return true
	end)
end

A.CombatSounds = {
["Play_DX_Killer_Attack_Charge_Release"]={"halloween/combat/play_dx_killer_attack_charge_release_1.wav","halloween/combat/play_dx_killer_attack_charge_release_2.wav","halloween/combat/play_dx_killer_attack_charge_release_3.wav","halloween/combat/play_dx_killer_attack_charge_release_4.wav"},
["Play_DX_Killer_Attack_Melee"]={"halloween/combat/play_dx_killer_attack_melee_1.wav","halloween/combat/play_dx_killer_attack_melee_2.wav","halloween/combat/play_dx_killer_attack_melee_3.wav","halloween/combat/play_dx_killer_attack_melee_4.wav"},
["Play_DX_Killer_Attack_Swing"]={"halloween/combat/play_dx_killer_attack_swing_1.wav","halloween/combat/play_dx_killer_attack_swing_2.wav","halloween/combat/play_dx_killer_attack_swing_3.wav","halloween/combat/play_dx_killer_attack_swing_4.wav"},
["Play_WPN_Melee_Add_Attack_Whoosh_A"]={"halloween/combat/play_wpn_melee_add_attack_whoosh_a_1.wav","halloween/combat/play_wpn_melee_add_attack_whoosh_a_2.wav","halloween/combat/play_wpn_melee_add_attack_whoosh_a_3.wav","halloween/combat/play_wpn_melee_add_attack_whoosh_a_4.wav"},
["Play_WPN_Melee_Pick_Axe_Attack_Heavy"]={"halloween/combat/play_wpn_melee_pick_axe_attack_heavy_1.wav","halloween/combat/play_wpn_melee_pick_axe_attack_heavy_2.wav","halloween/combat/play_wpn_melee_pick_axe_attack_heavy_3.wav"},
["Play_WPN_Melee_Pick_Axe_Attack_Light_1"]={"halloween/combat/play_wpn_melee_pick_axe_attack_light_1_1.wav","halloween/combat/play_wpn_melee_pick_axe_attack_light_1_2.wav","halloween/combat/play_wpn_melee_pick_axe_attack_light_1_3.wav"},
["Play_WPN_Melee_Pitchfork_Attack_Light_1"]={"halloween/combat/play_wpn_melee_pitchfork_attack_light_1_1.wav","halloween/combat/play_wpn_melee_pitchfork_attack_light_1_2.wav","halloween/combat/play_wpn_melee_pitchfork_attack_light_1_3.wav"},
["Play_WPN_Melee_Pitchfork_Attack_Light_2"]={"halloween/combat/play_wpn_melee_pitchfork_attack_light_2_1.wav","halloween/combat/play_wpn_melee_pitchfork_attack_light_2_2.wav","halloween/combat/play_wpn_melee_pitchfork_attack_light_2_3.wav"},
["Play_WPN_Melee_Pitchfork_Attack_Light_3"]={"halloween/combat/play_wpn_melee_pitchfork_attack_light_3_1.wav","halloween/combat/play_wpn_melee_pitchfork_attack_light_3_2.wav","halloween/combat/play_wpn_melee_pitchfork_attack_light_3_3.wav"},
["Play_WPN_Melee_Wood_Axe_Attack_Light_1"]={"halloween/combat/play_wpn_melee_wood_axe_attack_light_1_1.wav","halloween/combat/play_wpn_melee_wood_axe_attack_light_1_2.wav","halloween/combat/play_wpn_melee_wood_axe_attack_light_1_3.wav"},
["Play_WPN_Melee_Wood_Axe_Attack_Light_2"]={"halloween/combat/play_wpn_melee_wood_axe_attack_light_2_1.wav","halloween/combat/play_wpn_melee_wood_axe_attack_light_2_2.wav","halloween/combat/play_wpn_melee_wood_axe_attack_light_2_3.wav"},
["Play_WPN_Melee_Wood_Axe_Attack_Light_3"]={"halloween/combat/play_wpn_melee_wood_axe_attack_light_3_1.wav","halloween/combat/play_wpn_melee_wood_axe_attack_light_3_2.wav","halloween/combat/play_wpn_melee_wood_axe_attack_light_3_3.wav"},
}
function A.AttackSound(weapon, attack, index)
 local key = weapon:GetNW2String("HK.WeaponType", "knife")
 if key == "knife" then return attack.sound or weapon.SwingSound end
 local names = {hatchet="Add_Attack_Whoosh_A",axe="Wood_Axe_Attack_Light_"..math.min(index,3),pickaxe=attack.heavy and "Pick_Axe_Attack_Heavy" or "Pick_Axe_Attack_Light_1",pitchfork="Pitchfork_Attack_Light_"..math.min(index,3)}
 local pool = A.CombatSounds["Play_WPN_Melee_"..(names[key] or "Add_Attack_Whoosh_A")]
 return pool and pool[math.random(#pool)] or weapon.SwingSound
end
function A.AttackVoice(attack)
 local pool = A.CombatSounds[attack.heavy and "Play_DX_Killer_Attack_Charge_Release" or "Play_DX_Killer_Attack_Melee"]
 return pool and pool[math.random(#pool)]
end

if CLIENT then
 hook.Add("NetworkEntityCreated", "myers/arsenal/projectile-hand", function(entity)
  if entity:GetClass() ~= "prop_dynamic" and entity:GetClass() ~= "prop_dynamic_override" then return end
  local created = CurTime()
  local previousRender = entity.RenderOverride
  local started, offset, initialAngle
  entity.RenderOverride = function(projectile)
   local key = projectile:GetNW2String("HK.ProjectileType", "")
   if key ~= "hatchet" and key ~= "pitchfork" then
    if previousRender then previousRender(projectile) else projectile:DrawModel() end
    if CurTime() - created > 0.25 then projectile.RenderOverride = previousRender end
    return
   end
   if not started then
    local owner = projectile:GetOwner()
    local attachment = IsValid(owner) and owner.HalloweenKnifeAttachment
    offset = attachment and attachment.Pos - projectile:GetPos() or vector_origin
    initialAngle = attachment and attachment.Ang or projectile:GetAngles()
    started = CurTime()
   end
   local weight = math.Clamp((CurTime() - started) / 0.12, 0, 1)
   projectile:SetRenderOrigin(projectile:GetPos() + offset * (1 - weight))
   projectile:SetRenderAngles(LerpAngle(weight, initialAngle, projectile:GetAngles()))
   projectile:DrawModel()
   projectile:SetRenderOrigin(nil)
   projectile:SetRenderAngles(nil)
   if weight >= 1 then projectile.RenderOverride = previousRender end
  end
 end)
end

A.AimWalkSpeeds = {bck=24.781489,bcklft=31.518147,bckrgt=35.148217,fwd=28.944577,fwdlft=34.817038,fwdrgt=33.961393,lft=21.609384,rgt=29.353912}
local AIM_DIRECTIONS = {"fwd", "fwdlft", "lft", "bcklft", "bck", "bckrgt", "rgt", "fwdrgt"}
function A.AimWalkSpeed(direction, facing)
 local delta = math.NormalizeAngle(direction:Angle().y - facing)
 local index = math.floor((delta + 22.5) / 45) % 8 + 1
 return A.AimWalkSpeeds[AIM_DIRECTIONS[index]]
end
