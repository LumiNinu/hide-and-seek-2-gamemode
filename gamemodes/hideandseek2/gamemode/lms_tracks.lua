if SERVER then AddCSLuaFile("lms_sync.lua") end
include("lms_sync.lua")

HS2_LMS_TRACKS = {
	{
		name = "FOR ALL OF US - Pest vs Guiltridden (Forsaken LMS OST)",
		file = "content/sound/hs2/music/lms/FOR ALL OF US.mp3",
		-- только для Double Trouble: багровое зарево, жжёная бумага, пламя по буквам
		dtOnly = true,
		theme = { font = "Rubik Distressed", ink = { 14, 8, 10 }, accent = { 128, 18, 24 }, hi = { 226, 74, 44 }, paper = { 238, 226, 208 },
			fx = "sparks", textFx = "burn", enter = "rise", bpm = 132,
			lyric = { style = "punch", color = { 255, 120, 84 } } },
		effects = {
			{ time = 19.75, type = "hero",    length = 2.4, power = 0.82 },
			{ time = 36.00, type = "hero",    length = 2.4, power = 0.9 },
			{ time = 45.25, type = "hero",    length = 2.6, power = 0.95 },
			{ time = 53.50, type = "tension", length = 4.5 },
			{ time = 62.25, type = "hero",    length = 2.6, power = 0.9 },
			{ time = 69.50, type = "finale",  length = 5.5 },
		},
		volume = 0.85,
		duration = 75.68,
		chars = nil,
		lyrics = {}, -- инструментал
	},
	{
		name = "SURVIVAL FOR THE FITTEST - Slasher vs Guest 1337 (Forsaken LMS)",
		file = "content/sound/hs2/music/lms/SURVIVAL FOR THE FITTEST.mp3",
		-- раскалённый металл и лезвия: красный на чёрном, рубленый шрифт
		theme = { font = "Russo One", ink = { 12, 6, 6 }, accent = { 200, 26, 26 }, hi = { 255, 120, 60 }, paper = { 240, 226, 210 },
			fx = "blades", textFx = "chroma", enter = "drop", bpm = 150,
			lyric = { style = "punch", color = { 255, 96, 84 } } },
		effects = {
			{ time = 19.50, type = "hero",    length = 2.4, power = 0.8 },
			{ time = 36.25, type = "hero",    length = 2.4, power = 0.85 },
			{ time = 51.25, type = "hero",    length = 2.6, power = 0.95 },
			{ time = 67.00, type = "tension", length = 4.5 },
			{ time = 79.00, type = "finale",  length = 5.5 },
		},
		volume = 0.85,
		duration = 85.03,
		chars = nil,
		lyrics = {}, -- инструментал
	},
	{
		name = "Build to Break - Sonic solo theme (Fractured Genesis UST)",
		file = "content/sound/hs2/music/lms/BUILD TO BREAK.mp3",
		-- сталь и неон: холодный циан на графите
		theme = { font = "Play", ink = { 8, 12, 16 }, accent = { 40, 150, 190 }, hi = { 140, 226, 255 }, paper = { 226, 238, 244 },
			fx = "hex", textFx = "float", enter = "drop", bpm = 140,
			lyric = { style = "zoom", color = { 150, 220, 255 } } },
		effects = {
			{ time = 9.50,  type = "hero",    length = 2.2, power = 0.8 },
			{ time = 22.00, type = "hero",    length = 2.4, power = 0.85 },
			{ time = 41.00, type = "hero",    length = 2.6, power = 0.9 },
			{ time = 61.50, type = "tension", length = 5.0 },
			{ time = 71.50, type = "finale",  length = 5.5 },
		},
		volume = 0.85,
		duration = 78.03,
		chars = nil,
		lyrics = {}, -- инструментал
	},
	{
		name = "2v3 Double Trouble LMS - Forsaken OST (Alt Take Cover)",
		file = "content/sound/hs2/music/lms/DOUBLE TROUBLE 2v3.mp3",
		-- только для Double Trouble: помехи и белый шум на чёрном
		dtOnly = true,
		theme = { font = "Rubik Glitch", ink = { 10, 10, 12 }, accent = { 190, 30, 40 }, hi = { 240, 240, 240 }, paper = { 232, 232, 236 },
			fx = "static", textFx = "chroma", enter = "drop", bpm = 128,
			lyric = { style = "punch", color = { 255, 90, 90 } } },
		effects = {
			{ time = 13.25, type = "hero",    length = 2.2, power = 0.8 },
			{ time = 25.00, type = "hero",    length = 2.4, power = 0.85 },
			{ time = 39.75, type = "hero",    length = 2.4, power = 0.9 },
			{ time = 54.75, type = "tension", length = 4.5 },
			{ time = 74.00, type = "finale",  length = 5.5 },
		},
		volume = 0.85,
		duration = 80.04,
		chars = nil,
		lyrics = {}, -- инструментал
	},
	{
		name = "INSANITY - Die Of Death (Double Trouble LMS, Forsaken UST)",
		file = "content/sound/hs2/music/lms/INSANITY.mp3",
		-- тоже только для Double Trouble: спираль и пиксельный шрифт
		dtOnly = true,
		theme = { font = "Press Start 2P", ink = { 12, 6, 8 }, accent = { 160, 20, 30 }, hi = { 255, 90, 70 }, paper = { 238, 224, 208 },
			fx = "spiral", textFx = "chroma", enter = "drop", bpm = 120,
			lyric = { style = "punch", color = { 255, 80, 80 } } },
		effects = {
			{ time = 10.25, type = "tension", length = 5.0 },
			{ time = 31.75, type = "hero",    length = 2.6, power = 0.95 },
			{ time = 54.25, type = "finale",  length = 6.0 },
		},
		volume = 0.85,
		duration = 80.27,
		chars = nil,
		lyrics = {}, -- инструментал
	},
	{
		name = "AND THE SERAPHIM WEPT - Two Time vs Azure (Forsaken LMS)",
		file = "content/sound/hs2/music/lms/AND THE SERAPHIM WEPT.mp3",
		-- бледное золото и звёзды: траурный, но светлый
		theme = { font = "Ruslan Display", ink = { 12, 10, 14 }, accent = { 150, 120, 60 }, hi = { 255, 226, 160 }, paper = { 240, 234, 220 },
			fx = "stars", textFx = "float", enter = "zoom", bpm = 90,
			lyric = { style = "rise", color = { 255, 226, 168 } } },
		effects = {
			{ time = 29.50, type = "hero",    length = 2.6, power = 0.8 },
			{ time = 46.25, type = "hero",    length = 2.4, power = 0.85 },
			{ time = 68.25, type = "hero",    length = 2.6, power = 0.9 },
			{ time = 77.75, type = "tension", length = 5.0 },
			{ time = 86.75, type = "finale",  length = 6.0 },
		},
		volume = 0.85,
		duration = 93.05,
		chars = nil,
		lyrics = {}, -- инструментал
	},
{
		name = "DEAD RINGER Guest 666 vs Noob - Exedious",
		file = "content/sound/hs2/music/lms/DEAD RINGER.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Rubik Glitch", ink = { 12, 8, 10 }, accent = { 150, 14, 20 }, hi = { 220, 40, 40 }, paper = { 240, 232, 220 },
			fx = "glitch", textFx = "chroma", enter = "drop", bpm = 118,
			lyric = { style = "punch", color = { 255, 90, 90 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 9.0, type = "flash", color = { 220, 40, 40 }, alpha = 110, length = 0.35 },
		},
		volume = 0.8,
		duration = 94.6, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "CLOSE TO ME (Red Moonrise Mix) - Epic",
		file = "content/sound/hs2/music/lms/CLOSE TO ME.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Marck Script", ink = { 18, 6, 10 }, accent = { 120, 10, 30 }, hi = { 200, 40, 60 }, paper = { 250, 226, 226 },
			fx = "hearts", textFx = "float", enter = "zoom", bpm = 98.5,
			lyric = { style = "sway", color = { 255, 140, 150 } } },
		volume = 0.8,
		duration = 78.6, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 7.0, text = "Close to me...", duration = 1.5 },
			{ time = 8.6, text = "Close to me...", duration = 1.5 },
			{ time = 10.3, text = "Close to me...", duration = 1.5 },
			{ time = 12.0, text = "Close to me...", duration = 2.0 },
			{ time = 26.4, text = "Close to me...", duration = 1.4 },
			{ time = 27.9, text = "Close to me...", duration = 1.5 },
			{ time = 29.5, text = "Close to me...", duration = 1.4 },
			{ time = 31.0, text = "Close to me...", duration = 1.4 },
			{ time = 32.5, text = "Close to me...", duration = 1.4 },
			{ time = 34.4, text = "Close to me...", duration = 1.5 },
			{ time = 36.0, text = "Close to me...", duration = 1.4 },
			{ time = 52.0, text = "Close to me!", duration = 1.4 },
			{ time = 53.5, text = "Close to me!", duration = 1.4 },
			{ time = 55.0, text = "Close to me!", duration = 1.5 },
			{ time = 56.6, text = "Close to me!", duration = 1.5 },
			{ time = 58.2, text = "Close to me!", duration = 1.5 },
			{ time = 59.8, text = "Close to me!", duration = 1.5 },
			{ time = 61.4, text = "Close to me!", duration = 2.0 },
			{ time = 69.4, text = "Close to me...", duration = 2.5 },
		},
	},
	{
		name = "Carpenter Brut - TURBO KILLER METAL COVER by RichaadEB",
		file = "content/sound/hs2/music/lms/Carpenter Brut TURBO KILLER.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Russo One", ink = { 16, 6, 30 }, accent = { 230, 40, 150 }, hi = { 60, 220, 255 }, paper = { 255, 235, 250 },
			fx = "bars", textFx = "shake", enter = "slide", bpm = 0,
			lyric = { style = "rise", color = { 255, 120, 220 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 11.2, type = "flash", color = { 60, 220, 255 }, alpha = 110, length = 0.35 },
		},
		volume = 0.8,
		duration = 100.7, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "Altars of Apostasy - Heaven Pierce Her",
		file = "content/sound/hs2/music/lms/Altars of Apostasy.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Yeseva One", ink = { 20, 10, 6 }, accent = { 150, 110, 30 }, hi = { 240, 200, 90 }, paper = { 250, 240, 215 },
			fx = "rays", textFx = "neon", enter = "zoom", bpm = 0,
			lyric = { style = "zoom", color = { 255, 215, 120 } } },
		volume = 0.8,
		duration = 99.6, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "Berserk - My Brother METAL REMIX by Vincent Moretto",
		file = "content/sound/hs2/music/lms/Berserk My Brother.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Ruslan Display", ink = { 10, 10, 12 }, accent = { 110, 16, 18 }, hi = { 200, 30, 30 }, paper = { 220, 220, 225 },
			fx = "blood", textFx = "burn", enter = "drop", bpm = 128,
			lyric = { style = "punch", color = { 240, 60, 60 } } },
		volume = 0.8,
		duration = 98.1, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 0.0, text = "My brother...", duration = 1.6 },
			{ time = 2.0, text = "Come join me...", duration = 1.5 },
			{ time = 4.0, text = "In battle we are stronger...", duration = 3.0 },
			{ time = 7.5, text = "When two now will falter...", duration = 3.7 },
			{ time = 11.0, text = "Sacrifice to the altar...", duration = 3.5 },
			{ time = 15.0, text = "My brother...", duration = 1.6 },
			{ time = 16.8, text = "Come join me...", duration = 1.6 },
			{ time = 18.5, text = "In battle we are stronger...", duration = 3.7 },
			{ time = 22.3, text = "When two now will falter...", duration = 3.1 },
			{ time = 26.0, text = "Sacrifice to the altar...", duration = 3.5 },
			{ time = 66.5, text = "My brother...", duration = 1.6 },
			{ time = 68.4, text = "Come join me...", duration = 1.5 },
			{ time = 70.0, text = "In battle we are stronger...", duration = 3.0 },
			{ time = 74.0, text = "When two now will falter...", duration = 3.7 },
			{ time = 77.6, text = "Sacrifice to the altar...", duration = 3.5 },
			{ time = 81.3, text = "My brother...", duration = 1.6 },
			{ time = 83.2, text = "Come join me...", duration = 1.6 },
			{ time = 85.0, text = "In battle we are stronger...", duration = 3.7 },
			{ time = 88.8, text = "When two now will falter...", duration = 3.5 },
			{ time = 92.4, text = "Sacrifice to the altar...", duration = 3.5 },
		},
	},
	{
		name = "Break Free (Ft. Rob Lundgren) - ThatGuyRamon",
		file = "content/sound/hs2/music/lms/Break Free.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Play", ink = { 10, 14, 24 }, accent = { 230, 110, 20 }, hi = { 255, 170, 60 }, paper = { 240, 244, 255 },
			fx = "comets", textFx = "wave", enter = "rise", bpm = 0,
			lyric = { style = "bounce", color = { 255, 170, 80 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 25.6, type = "flash", color = { 255, 170, 60 }, alpha = 150, length = 0.35 },
			{ time = 25.6, type = "shake", power = 4, length = 0.6 },
			{ time = 25.6, type = "vignette", color = { 230, 110, 20 }, alpha = 60, length = 1.6 },
		},
		volume = 2.5,
		duration = 95.1, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 26.0, text = "Run around, dependent on the ground...", duration = 1.0 },
			{ time = 27.0, text = "You made me feel that freedom brings the speed of sound...", duration = 4.0 },
			{ time = 31.2, text = "So keep it rollin', you'll never slow it down...", duration = 2.6 },
			{ time = 34.0, text = "Just keep it real!", duration = 2.0 },
			{ time = 37.0, text = "Upside down, just never turn around...", duration = 2.4 },
			{ time = 39.5, text = "You made me bigger than fate, go for another round...", duration = 2.5 },
			{ time = 42.4, text = "So keep it moving, you'll never slow it down...", duration = 3.5 },
			{ time = 46.2, text = "I am what's real!", duration = 2.0 },
			{ time = 48.5, text = "Hills are fading green...", duration = 1.4 },
			{ time = 49.9, text = "Unravel at the seams...", duration = 5.0 },
			{ time = 56.0, text = "BREAK ME FREE!", duration = 3.8 },
			{ time = 61.0, text = "Running to the end of time, just one more round...", duration = 3.25 },
			{ time = 64.3, text = "I'm risking my life on this mess I found...", duration = 2.8 },
			{ time = 67.2, text = "Hear these voices that call to me...", duration = 2.1 },
			{ time = 70.0, text = "To break away and try to find my way back...", duration = 3.2 },
			{ time = 73.3, text = "To the home that you took from me...", duration = 1.7 },
			{ time = 75.5, text = "I'm everything you want, all you want to be...", duration = 2.2 },
			{ time = 78.0, text = "I won't ever fall down...", duration = 2.9 },
			{ time = 81.0, text = "Give me strength so I can BREAK FREE!", duration = 4.0 },
		},
	},
	{
		name = "Comic VS Savior (concept) - HyperTheGlitch",
		file = "content/sound/hs2/music/lms/Comic VS Savior.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Balsamiq Sans", ink = { 20, 20, 24 }, accent = { 250, 210, 20 }, hi = { 230, 40, 40 }, paper = { 255, 255, 255 },
			fx = "halftone", textFx = "bounce", enter = "drop", bpm = 0,
			lyric = { style = "punch", color = { 255, 225, 40 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 4.4, type = "flash", color = { 230, 40, 40 }, alpha = 150, length = 0.35 },
			{ time = 4.4, type = "shake", power = 6, length = 0.6 },
			{ time = 4.4, type = "vignette", color = { 250, 210, 20 }, alpha = 60, length = 1.6 },
			{ time = 19.5, type = "flash", color = { 230, 40, 40 }, alpha = 110, length = 0.35 },
			{ time = 58.4, type = "flash", color = { 230, 40, 40 }, alpha = 150, length = 0.35 },
			{ time = 58.4, type = "shake", power = 4, length = 0.6 },
			{ time = 58.4, type = "vignette", color = { 250, 210, 20 }, alpha = 60, length = 1.6 },
		},
		volume = 0.8,
		duration = 81.9, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "CREATION OF HATRED (1x1x1x1 vs Shedletsky) - Exedious",
		file = "content/sound/hs2/music/lms/CREATION OF HATRED.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Press Start 2P", ink = { 4, 12, 6 }, accent = { 40, 170, 60 }, hi = { 120, 255, 110 }, paper = { 210, 255, 210 },
			fx = "matrix", textFx = "flicker", enter = "type", bpm = 0,
			lyric = { style = "chars", color = { 120, 255, 120 } } },
		volume = 0.8,
		duration = 92.1, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "DOOMSPIRE (HairyTwinkle Shedletsky VS Pedro.EXE John Doe) - Imperfect",
		file = "content/sound/hs2/music/lms/DOOMSPIRE.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Oi", ink = { 14, 8, 8 }, accent = { 160, 40, 20 }, hi = { 240, 90, 40 }, paper = { 245, 230, 215 },
			fx = "embers", textFx = "jitter", enter = "drop", bpm = 0,
			lyric = { style = "punch", color = { 255, 120, 60 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 12.4, type = "flash", color = { 240, 90, 40 }, alpha = 150, length = 0.35 },
			{ time = 12.4, type = "shake", power = 4, length = 0.6 },
			{ time = 12.4, type = "vignette", color = { 160, 40, 20 }, alpha = 60, length = 1.6 },
		},
		volume = 0.8,
		duration = 91.3, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 12.15, text = "K-K-Kaboom!", duration = 0.9 },-- Куплет 1
			{ time = 13.2, text = "I feel your power...", duration = 0.9 },
			{ time = 14.3, text = "Gonna watch you crumble...", duration = 0.7 },
			{ time = 15.2, text = "Feel the power...", duration = 0.7 },
			{ time = 16.5, text = "Harry Tinkles in the game...", duration = 2.3 },
			{ time = 18.0, text = "What a stupid name you have...", duration = 1.5 },
			{ time = 19.6, text = "Pedro, they say...", duration = 1.0 },
			{ time = 20.8, text = "No chance against my sword...", duration = 1.0 },
			{ time = 22.0, text = "You're no longer in the game!", duration = 1.3 },
			{ time = 23.4, text = "Kaboom!", duration = 0.7 },
			{ time = 24.25, text = "I feel your power...", duration = 0.75 },
			{ time = 25.2, text = "Gonna watch you crumble...", duration = 0.8 },
			{ time = 26.0, text = "Feel the power...", duration = 1.0 },
			{ time = 27.5, text = "Hairy Twinkles in the game...", duration = 1.3 },
			{ time = 29.2, text = "There's no escape against me...", duration = 0.7 },
			{ time = 30.25, text = "I should be the one killing...", duration = 1.6 },
			{ time = 32.0, text = "So run away or come and face your face!", duration = 2.3 },
			{ time = 34.4, text = "Be wary of Twinkle...", duration = 1.0 },
			{ time = 35.8, text = "Bow to the name...", duration = 0.8 },
			{ time = 37.1, text = "Hackers will fall off...", duration = 1.0 },
			{ time = 38.3, text = "I burn them in flame...", duration = 1.4 },
			{ time = 39.8, text = "One by one they all get clapped...", duration = 2.2 },
			{ time = 42.3, text = "Forsaken King...", duration = 0.8 },
			{ time = 43.5, text = "F-F-Forsaken King!", duration = 1.7 },
			{ time = 45.2, text = "Boom! There goes your tower...", duration = 2.0 },
			{ time = 47.3, text = "Watch it crumble...", duration = 0.8 },
			{ time = 48.0, text = "Feel the power...", duration = 1.15 },
			{ time = 49.25, text = "Harry Tinkles in the game...", duration = 1.9 },
			{ time = 51.4, text = "No escape...", duration = 1.0 },
			{ time = 52.8, text = "Time to face your fate...", duration = 1.2 },
			{ time = 54.2, text = "There's no... there's no... there's no debate!", duration = 1.8 },
			{ time = 56.1, text = "K-K-Kaboom!", duration = 0.9 },
			{ time = 57.05, text = "I feel your power...", duration = 1.0 },
			{ time = 58.3, text = "Watch you crumble...", duration = 0.9 },
			{ time = 59.3, text = "Feel the power...", duration = 0.9 },
			{ time = 60.2, text = "Harry Tinkles in the game...", duration = 2.0 },
			{ time = 62.3, text = "No escape...", duration = 0.9 },
			{ time = 63.5, text = "Time to face your fate...", duration = 1.3 },
			{ time = 65.2, text = "There's no... there's no... there's no debate!", duration = 1.9 },
			{ time = 67.2, text = "Kaboom!", duration = 0.9 },
			{ time = 68.2, text = "I feel your power...", duration = 0.9 },
			{ time = 69.2, text = "Gonna watch you crumble...", duration = 0.7 },
			{ time = 70.0, text = "Feel the power...", duration = 0.9 },
			{ time = 71.2, text = "Harry Tinkles in the game...", duration = 1.3 },
			{ time = 72.6, text = "What a stupid name you have...", duration = 1.5 },
			{ time = 74.3, text = "Pedro, they say...", duration = 1.1 },
			{ time = 75.5, text = "No chance against my sword...", duration = 1.1 },
			{ time = 76.8, text = "You're no longer in the game!", duration = 1.3 },
			{ time = 78.2, text = "Kaboom!", duration = 0.7 },
			{ time = 79.0, text = "I feel your power...", duration = 1.0 },
			{ time = 80.2, text = "Gonna watch you crumble...", duration = 0.7 },
			{ time = 81.0, text = "Feel the power...", duration = 0.9 },
			{ time = 82.3, text = "Harry Tinkles in the game...", duration = 1.3 },
			{ time = 84.0, text = "There's no escape against me...", duration = 0.9 },
			{ time = 85.0, text = "I should be the one killing...", duration = 1.3 },
			{ time = 86.6, text = "So run away or come and face your face!", duration = 2.6 },
			{ time = 89.5, text = "That's a wrap!", duration = 2.0 },
		},
	},
	{
		name = "ERROR 264  (Noob Cosplay VS Yourself) - Imperfect",
		file = "content/sound/hs2/music/lms/ERROR 264.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "PT Mono", ink = { 6, 14, 60 }, accent = { 30, 80, 200 }, hi = { 120, 180, 255 }, paper = { 235, 240, 255 },
			fx = "scan", textFx = "sway", enter = "type", bpm = 0,
			lyric = { style = "chars", color = { 170, 200, 255 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 20.0, type = "flash", color = { 120, 180, 255 }, alpha = 110, length = 0.35 },
			{ time = 80.1, type = "flash", color = { 120, 180, 255 }, alpha = 110, length = 0.35 },
		},
		volume = 0.8,
		duration = 94.9, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "HELLDIVERS 2 SONG Last Man Standing - DAGames",
		file = "content/sound/hs2/music/lms/helldivers 2 Last Man Standing.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Rubik Mono One", ink = { 14, 14, 12 }, accent = { 230, 190, 20 }, hi = { 255, 225, 80 }, paper = { 245, 240, 220 },
			fx = "sparks", textFx = "pulse", enter = "rise", bpm = 118,
			lyric = { style = "zoom", color = { 255, 220, 60 } } },
		volume = 0.8,
		duration = 90.5, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 0.9, text = "But die a hero!", duration = 1.8 },
			{ time = 3.4, text = "Hell reigns from the heavens...", duration = 2.5 },
			{ time = 6.0, text = "From the stars we descended...", duration = 3.5 },
			{ time = 9.7, text = "We came to ace the landing...", duration = 2.8 },
			{ time = 13.8, text = "Hold the line like life`s defenders...", duration = 2.6 },
			{ time = 16.5, text = "As the scars turn to embers...", duration = 2.8 },
			{ time = 19.4, text = "Remember — you may die...", duration = 2.1 },
			{ time = 21.6, text = "BUT DIE LIKE YOU'RE THE LAST MAN STANDING!", duration = 5.9 },
			{ time = 27.6, text = "Faster! (Faster)", duration = 2.0 },
			{ time = 29.7, text = "Claim us from bastards", duration = 2.7 },
			{ time = 31.5, text = "Time for disaster!", duration = 2.0 },
			{ time = 33.6, text = "Taking our homes!", duration = 1.9 },
			{ time = 35.6, text = "Climb hard! (Climb hard)", duration = 1.8 },
			{ time = 37.5, text = "Write a new chapter", duration = 1.9 },
			{ time = 39.6, text = "Make them your masters!", duration = 1.8 },
			{ time = 41.5, text = "Dive through the bone!", duration = 1.8 },
			{ time = 43.4, text = "Cast them down!", duration = 1.9 },
			{ time = 45.4, text = "Climb atop extractors!", duration = 2.1 },
			{ time = 47.6, text = "Beacon the broadcasters", duration = 1.8 },
			{ time = 49.5, text = "Dive bomb like drones", duration = 1.8 },
			{ time = 51.4, text = "In the end, we'll strive", duration = 1.8 },
			{ time = 53.6, text = "You'll be their master!", duration = 1.9 },
			{ time = 55.6, text = "Bring it all home faster", duration = 1.9 },
			{ time = 57.6, text = "Reclaim the Throne!", duration = 5.0 },
			{ time = 65.6, text = "RECLAIM THE THRONE!", duration = 5.0 },
			{ time = 74.5, text = "BREATHE NEW LIFE INTO YOUR VEINS!", duration = 4.7 },
			{ time = 79.6, text = "BRING THEM ALL TO THEIR KNEES!", duration = 3.0 },
			{ time = 83.4, text = "NO MORE WAITING ON LIBERTY...", duration = 4.0 },
			{ time = 87.5, text = "BRING US THE DREAM!", duration = 3.0 },
		},
	},
	{
		name = "MADE TO HATE YOU (feat. Gianni Matragrano) (Cybergrind Remix)",
		file = "content/sound/hs2/music/lms/MADE TO HATE YOU.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Rubik Distressed", ink = { 10, 4, 4 }, accent = { 190, 10, 10 }, hi = { 255, 50, 40 }, paper = { 245, 225, 220 },
			fx = "blades", textFx = "shake", enter = "drop", bpm = 0,
			lyric = { style = "punch", color = { 255, 60, 50 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 8.8, type = "flash", color = { 255, 50, 40 }, alpha = 150, length = 0.35 },
			{ time = 8.8, type = "shake", power = 4, length = 0.6 },
			{ time = 8.8, type = "vignette", color = { 190, 10, 10 }, alpha = 60, length = 1.6 },
			{ time = 31.3, type = "flash", color = { 255, 50, 40 }, alpha = 110, length = 0.35 },
		},
		volume = 0.8,
		duration = 95.8, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 10.0, text = "Every soul that you slaughter...", duration = 1.5 },
			{ time = 12.7, text = "Each layer of Hades...", duration = 1.5 },
			{ time = 15.5, text = "Run red with the blood...", duration = 1.6 },
			{ time = 18.0, text = "Of your pointless crusade!", duration = 1.5 },
			{ time = 20.5, text = "Until my final breath...", duration = 1.4 },
			{ time = 23.0, text = "I will grind you to dust!", duration = 1.7 },
			{ time = 26.0, text = "'Til the dust begs for death!", duration = 1.2 },
			{ time = 28.7, text = "YOU INSIGNIFICANT FUCK!", duration = 2.0 },
			{ time = 74.0, text = "There ain't nothing that'll stop the fight...", duration = 1.3 },
			{ time = 75.4, text = "It's that hatred, malice, no wrong or right...", duration = 1.1 },
			{ time = 76.6, text = "Man, I'm through with morals, I've seen the light...", duration = 1.2 },
			{ time = 78.3, text = "Fight like an animal, prove your might!", duration = 1.0 },
			{ time = 79.4, text = "I'm a whole new beast (The apostle of hate)", duration = 1.3 },
			{ time = 80.8, text = "Send your rounds, I'ma shatter you (Back in your lane)", duration = 1.3 },
			{ time = 82.2, text = "Not a council could counter me (Don't you dare run away)", duration = 1.2 },
			{ time = 83.5, text = "YOU NEED MORE POWER!", duration = 1.1 },
			{ time = 84.7, text = "Machine", duration = 0.8 },
			{ time = 86.0, text = "By the hands of God made clean...", duration = 1.8 },
			{ time = 88.6, text = "Oh, I wanna watch you bleed", duration = 2.2 },
			{ time = 91.2, text = "You were made to be subdued", duration = 1.7 },
			{ time = 93.8, text = "AND I WAS MADE TO HATE YOU...", duration = 2.0 },
		},
	},
	{
		name = "MECHANICAL INFERNO - YANXVICH",
		file = "content/sound/hs2/music/lms/MECHANICAL INFERNO.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Stalinist One", ink = { 16, 10, 6 }, accent = { 200, 90, 20 }, hi = { 255, 150, 40 }, paper = { 240, 232, 220 },
			fx = "hex", textFx = "jitter", enter = "zoom", bpm = 0,
			lyric = { style = "flicker", color = { 255, 150, 60 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 12.9, type = "flash", color = { 255, 150, 40 }, alpha = 150, length = 0.35 },
			{ time = 12.9, type = "shake", power = 6, length = 0.6 },
			{ time = 12.9, type = "vignette", color = { 200, 90, 20 }, alpha = 60, length = 1.6 },
		},
		volume = 0.8,
		duration = 115.7, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "OBSESSION (with lyrics) COMPASS REMIX - Peppermyntzz",
		file = "content/sound/hs2/music/lms/OBSESSION COMPASS REMIX.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Pacifico", ink = { 18, 6, 24 }, accent = { 150, 40, 160 }, hi = { 240, 110, 200 }, paper = { 250, 232, 250 },
			fx = "petals", textFx = "float", enter = "zoom", bpm = 0,
			lyric = { style = "fade", color = { 240, 150, 230 } } },
		volume = 0.8,
		duration = 90.5, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 0.8, text = "Hold on tight...", duration = 3.8 },
			{ time = 4.8, text = "My compass is curiosity...", duration = 5.2 },
			{ time = 10.3, text = "My compass is curiosity...", duration = 5.5 },
			{ time = 15.9, text = "I'm piercing through the roof that strangled you and me...", duration = 6.3 },
			{ time = 22.4, text = "Let us be free!", duration = 5.0 },
			{ time = 44.7, text = "Hold on tight...", duration = 3.5 },
			{ time = 48.5, text = "My compass is curiosity...", duration = 5.5 },
			{ time = 54.0, text = "My compass is curiosity...", duration = 5.2 },
			{ time = 59.5, text = "I'm piercing through the roof that strangled you and me...", duration = 6.5 },
			{ time = 66.2, text = "Let us be free!", duration = 4.8 },
		},
	},
	{
		name = "ONE BOUNCE (ALTERNATE) - Imperfect",
		file = "content/sound/hs2/music/lms/ONE BOUNCE (ALTERNATE).mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Rubik Bubbles", ink = { 6, 20, 22 }, accent = { 20, 160, 160 }, hi = { 90, 240, 220 }, paper = { 230, 255, 250 },
			fx = "bubbles", textFx = "bounce", enter = "drop", bpm = 90,
			lyric = { style = "bounce", color = { 110, 240, 225 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 10.2, type = "flash", color = { 90, 240, 220 }, alpha = 110, length = 0.35 },
			{ time = 87.1, type = "flash", color = { 90, 240, 220 }, alpha = 150, length = 0.35 },
			{ time = 87.1, type = "shake", power = 4, length = 0.6 },
			{ time = 87.1, type = "vignette", color = { 20, 160, 160 }, alpha = 60, length = 1.6 },
		},
		volume = 0.8,
		duration = 93.1, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 63.1, text = "Buckling and bending", duration = 0.9 },
            { time = 64.1, text = "But never once will I break", duration = 1.3 },
            { time = 65.5, text = "A hundred thousand to one", duration = 1.0 },
            { time = 66.6, text = "Are the only odds that I'll take", duration = 1.4 },
            { time = 68.1, text = "So death can send its strongest warriors", duration = 3.0 },
            { time = 71.2, text = "I'll still stand atop victorious", duration = 2.5 },
            { time = 73.8, text = "I find it a bummer", duration = 0.8 },
            { time = 74.5, text = "You're just an army of frauds", duration = 1.3 },
            { time = 75.8, text = "You say you've got me outnumbered", duration = 1.0 },
            { time = 76.8, text = "I say you've evened the odds", duration = 2.2 },
            { time = 79.0, text = "You doubt the strength I hold within", duration = 2.2 },
            { time = 81.3, text = "Just one bounce back is all I need to win", duration = 4.0 },
		},
	},
	{
		name = "PERPETUITY (Epic Metal Cover) - GrandLineSymphony",
		file = "content/sound/hs2/music/lms/PERPETUITY.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Old Standard TT", ink = { 8, 12, 26 }, accent = { 40, 80, 170 }, hi = { 220, 190, 90 }, paper = { 240, 240, 250 },
			fx = "spiral", textFx = "neon", enter = "zoom", bpm = 0,
			lyric = { style = "rise", color = { 230, 210, 120 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 73.5, type = "flash", color = { 220, 190, 90 }, alpha = 110, length = 0.35 },
		},
		volume = 0.8,
		duration = 92.7, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "Pumpkin Rabbit LMS",
		file = "content/sound/hs2/music/lms/Pumpkin Rabbit Chase Theme.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Rubik Wet Paint", ink = { 14, 8, 4 }, accent = { 210, 100, 10 }, hi = { 255, 160, 40 }, paper = { 250, 236, 210 },
			fx = "pumpkins", textFx = "sway", enter = "drop", bpm = 128,
			lyric = { style = "punch", color = { 255, 160, 50 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 13.7, type = "flash", color = { 255, 160, 40 }, alpha = 150, length = 0.35 },
			{ time = 13.7, type = "shake", power = 6, length = 0.6 },
			{ time = 13.7, type = "vignette", color = { 210, 100, 10 }, alpha = 60, length = 1.6 },
			{ time = 69.8, type = "flash", color = { 255, 160, 40 }, alpha = 150, length = 0.35 },
			{ time = 69.8, type = "shake", power = 4, length = 0.6 },
			{ time = 69.8, type = "vignette", color = { 210, 100, 10 }, alpha = 60, length = 1.6 },
		},
		volume = 0.8,
		duration = 88.8, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "REMORSE REDUX (Guest 666 vs Noob) - Imperfect",
		file = "content/sound/hs2/music/lms/remorse redux.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Bad Script", ink = { 8, 12, 20 }, accent = { 70, 90, 120 }, hi = { 150, 180, 220 }, paper = { 225, 232, 245 },
			fx = "rain", textFx = "sway", enter = "slide", bpm = 0,
			lyric = { style = "fade", color = { 170, 200, 240 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 12.1, type = "flash", color = { 150, 180, 220 }, alpha = 110, length = 0.35 },
			{ time = 26.0, type = "flash", color = { 150, 180, 220 }, alpha = 110, length = 0.35 },
		},
		volume = 0.8,
		duration = 105.6, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 75.0, text = "Masked in scorn", duration = 2.3 },
            { time = 76.4, text = "We've reached the crest", duration = 4.1 },
            { time = 80.8, text = "Your veil's been torn", duration = 2.6 },
            { time = 83.5, text = "So be my Guest", duration = 3.0 },
            { time = 86.8, text = "And set the score", duration = 2.7 },
            { time = 89.6, text = "And give us the ending", duration = 2.5 },
            { time = 92.2, text = "We're both fighting for", duration = 6.0 },
		},
	},
	{
		name = "Through Patches of Violet - D.Meletis",
		file = "content/sound/hs2/music/lms/Through Patches of Violet.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Kurale", ink = { 14, 8, 22 }, accent = { 110, 60, 170 }, hi = { 190, 140, 250 }, paper = { 240, 232, 255 },
			fx = "fireflies", textFx = "wave", enter = "zoom", bpm = 0,
			lyric = { style = "sway", color = { 200, 160, 255 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 4.7, type = "flash", color = { 190, 140, 250 }, alpha = 110, length = 0.35 },
			{ time = 14.9, type = "flash", color = { 190, 140, 250 }, alpha = 110, length = 0.35 },
			{ time = 41.8, type = "flash", color = { 190, 140, 250 }, alpha = 150, length = 0.35 },
			{ time = 41.8, type = "shake", power = 4, length = 0.6 },
			{ time = 41.8, type = "vignette", color = { 110, 60, 170 }, alpha = 60, length = 1.6 },
		},
		volume = 0.8,
		duration = 96.1, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 41.3, text = "Round and round we go...", duration = 3.7 },
			{ time = 45.3, text = "Holding onto pain...", duration = 2.0 },
			{ time = 47.6, text = "Driven by our egos...", duration = 3.0 },
			{ time = 50.2, text = "Feelings (feelings) untold...", duration = 2.5 },
			{ time = 52.9, text = "Spinning our world...", duration = 2.3 },
			{ time = 55.6, text = "Visions of the past...", duration = 1.9 },
			{ time = 57.8, text = "That you could never know...", duration = 2.2 },
			{ time = 60.0, text = "'Cause I know...", duration = 1.6 },
			{ time = 61.8, text = "I must be the reason why...", duration = 3.0 },
			{ time = 65.3, text = "You have given up your smiles...", duration = 2.2 },
			{ time = 67.7, text = "And the hope inside your eyes...", duration = 2.3 },
			{ time = 70.2, text = "Has been stolen...", duration = 1.9 },
			{ time = 72.1, text = "I must be the reason why...", duration = 3.9 },
			{ time = 75.4, text = "You must tell me all these lies...", duration = 2.3 },
			{ time = 77.8, text = "Wishing you a better life...", duration = 2.4 },
			{ time = 80.3, text = "Without me by your side...", duration = 3.0 },
			{ time = 83.3, text = "The message has already been said...", duration = 3.9 },
			{ time = 87.3, text = " Through patches of violet", duration = 3.0 },
		},
	},
	{
		name = "An Enigmatic Encounter V2 - BenLab",
		file = "content/sound/hs2/music/lms/An Enigmatic Encounter.mp3",
		-- оформление плашки LMS и строк песни под этот трек (hs2_lms_themes)
		theme = { font = "Forum", ink = { 6, 8, 20 }, accent = { 50, 70, 160 }, hi = { 240, 240, 255 }, paper = { 235, 240, 255 },
			fx = "aurora", textFx = "pulse", enter = "type", bpm = 0,
			lyric = { style = "chars", color = { 220, 225, 255 } } },
		-- секунды «ударов» сняты с самого mp3 (резкий рост громкости)
		effects = {
			{ time = 6.7, type = "flash", color = { 240, 240, 255 }, alpha = 150, length = 0.35 },
			{ time = 6.7, type = "shake", power = 4, length = 0.6 },
			{ time = 6.7, type = "vignette", color = { 50, 70, 160 }, alpha = 60, length = 1.6 },
			{ time = 29.0, type = "flash", color = { 240, 240, 255 }, alpha = 150, length = 0.35 },
			{ time = 29.0, type = "shake", power = 6, length = 0.6 },
			{ time = 29.0, type = "vignette", color = { 50, 70, 160 }, alpha = 60, length = 1.6 },
			{ time = 71.6, type = "flash", color = { 240, 240, 255 }, alpha = 110, length = 0.35 },
		},
		volume = 0.8,
		duration = 104.1, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 1.5, text = "", duration = 2.5 },
			{ time = 5.0, text = "", duration = 2.5 },
			{ time = 9.0, text = "", duration = 2.5 },
			{ time = 13.0, text = "", duration = 3 }
		},
	},
	{
		name = "HIRAETH (Eternal Nightmare OST) - GhostNyx & IDunnoPato",
		file = "content/sound/hs2/music/lms/HIRAETH.mp3",
		-- тайминги сняты с mp3 (RMS/спектр): дроп 27.5, вокал с 56.0 по ~85.5, затухание к 103
		theme = { font = "Rubik Burned", ink = { 14, 8, 16 }, accent = { 140, 30, 100 }, hi = { 255, 110, 170 }, paper = { 248, 228, 238 },
			fx = "wisps", textFx = "haunt", enter = "zoom", bpm = 112,
			lyric = { style = "fade", color = { 255, 150, 190 } } },
		effects = {
			{ time = 27.5, type = "flash", color = { 255, 110, 170 }, alpha = 150, length = 0.35 },
			{ time = 27.5, type = "shake", power = 5, length = 0.6 },
			{ time = 56.0, type = "flash", color = { 255, 110, 170 }, alpha = 120, length = 0.35 },
			{ time = 56.0, type = "vignette", color = { 140, 30, 100 }, alpha = 60, length = 1.6 },
		},
		volume = 0.8,
		duration = 106.9, -- сек, длина mp3
		chars = nil,
		lyrics = {
			{ time = 56.0, text = "Oh, just to be", duration = 2.0 },
			{ time = 58.1, text = "Set me free", duration = 2.0 },
			{ time = 60.2, text = "Feel your hands across my", duration = 2.0 },
			{ time = 62.3, text = "Rough and ragged face", duration = 2.0 },
			{ time = 64.4, text = "Oh, it's not the same", duration = 2.0 },
			{ time = 66.5, text = "Truth I cannot wait", duration = 2.0 },
			{ time = 68.6, text = "To feel at home", duration = 2.0 },
			{ time = 70.7, text = "Again, wondering", duration = 2.0 },
			{ time = 72.8, text = "Where you went", duration = 2.0 },
			{ time = 74.9, text = "Taken all that I was", duration = 2.0 },
			{ time = 77.0, text = "Once to see again", duration = 2.0 },
			{ time = 79.1, text = "Split my heart within", duration = 2.0 },
			{ time = 81.2, text = "Took my blood, you sinned", duration = 2.0 },
			{ time = 83.3, text = "Against me your own demise", duration = 2.6 },
			{ time = 100.5, text = "Sorry...", duration = 2.5 }, -- spoken в самом конце (на Genius нет)
		},
	},
	{
		name = "[FURSCORNS RE-REMIX] remyboyz - Hydroboi ft. olly",
		file = "content/sound/hs2/music/lms/HYDROBOI.mp3",
		-- водная неоновая сонарная тема; трек нарезан до 1:50, текста нет
		theme = { font = "Neucha", ink = { 4, 14, 22 }, accent = { 20, 180, 190 }, hi = { 120, 255, 230 }, paper = { 225, 250, 246 },
			fx = "sonar", textFx = "wave", enter = "rise", bpm = 0,
			lyric = { style = "fade", color = { 120, 255, 230 } } },
		effects = {
			{ time = 5.5, type = "tension", length = 6.0, power = 0.45 },
			{ time = 15.0, type = "hero", length = 3.0, power = 0.9, big = true },
			{ time = 45.0, type = "tension", length = 6.0, power = 0.55 },
			{ time = 55.5, type = "hero", length = 3.2, power = 0.95, big = true },
			{ time = 93.2, type = "flash", color = { 120, 255, 230 }, alpha = 100, length = 0.3 },
			{ time = 93.2, type = "shake", power = 2.5, length = 0.4 },
		},
		volume = 0.85,
		duration = 110,
		chars = nil,
		lyrics = {},
	}
}

-- Дополнительные акценты сняты с локальных MP3 по всплескам энергии аудио.
local HS2_LMS_AUDIO_PEAKS = {
	["DEAD RINGER.mp3"] = { { 56.1, "hit" } },
	["CLOSE TO ME.mp3"] = { { 8.1, "hit" }, { 65.7, "lens" } },
	["Carpenter Brut TURBO KILLER.mp3"] = { { 23.2, "hit" }, { 34.0, "lens" } },
	["Altars of Apostasy.mp3"] = { { 10.9, "hit" }, { 54.5, "lens" }, { 83.9, "wash" } },
	["Berserk My Brother.mp3"] = { { 56.7, "hit" }, { 66.0, "wash" } },
	["Break Free.mp3"] = { { 35.0, "lens" }, { 50.8, "hit" } },
	["Comic VS Savior.mp3"] = { { 13.2, "hit" }, { 47.7, "lens" } },
	["CORRUPTED REFLECTION.mp3"] = { { 48.1, "hit" }, { 52.1, "wash" } },
	["CREATION OF HATRED.mp3"] = { { 8.0, "hit" }, { 25.0, "lens" }, { 71.0, "wash" } },
	["DOOMSPIRE.mp3"] = { { 50.8, "hit" }, { 61.8, "lens" } },
	["ERROR 264.mp3"] = { { 40.2, "hit" }, { 86.2, "wash" } },
	["helldivers 2 Last Man Standing.mp3"] = { { 28.5, "hit" }, { 58.8, "lens" }, { 80.7, "wash" } },
	["MADE TO HATE YOU.mp3"] = { { 55.1, "lens" }, { 79.5, "hit" } },
	["MECHANICAL INFERNO.mp3"] = { { 8.7, "hit" }, { 66.9, "lens" }, { 107.9, "wash" } },
	["OBSESSION COMPASS REMIX.mp3"] = { { 43.8, "hit" }, { 72.5, "lens" }, { 82.0, "wash" } },
	["ONE BOUNCE (ALTERNATE).mp3"] = { { 49.4, "hit" }, { 68.7, "lens" } },
	["PERPETUITY.mp3"] = { { 7.0, "hit" }, { 31.5, "lens" }, { 47.0, "wash" } },
	["Pumpkin Rabbit Chase Theme.mp3"] = { { 34.6, "hit" }, { 66.0, "lens" } },
	["remorse redux.mp3"] = { { 50.3, "hit" }, { 75.0, "wash" } },
	["Through Patches of Violet.mp3"] = { { 70.2, "hit" }, { 90.0, "lens" } },
	["An Enigmatic Encounter.mp3"] = { { 13.3, "hit" }, { 60.0, "lens" }, { 91.4, "wash" } },
	["HIRAETH.mp3"] = { { 41.0, "hit" }, { 70.8, "lens" }, { 92.5, "wash" }, { 98.5, "hit" } },
}

for _, track in ipairs(HS2_LMS_TRACKS) do
	local fileName = string.match(track.file or "", "[^/]+$")
	local peaks = HS2_LMS_AUDIO_PEAKS[fileName]
	if peaks then
		track.effects = track.effects or {}
		local hi = track.theme and track.theme.hi or { 255, 255, 255 }
		local accent = track.theme and track.theme.accent or { 255, 255, 255 }
		local grade = {
			math.min(0.08, (accent[1] or 0) / 255 * 0.08),
			math.min(0.08, (accent[2] or 0) / 255 * 0.08),
			math.min(0.08, (accent[3] or 0) / 255 * 0.08),
		}

		for _, peak in ipairs(peaks) do
			local time, style = peak[1], peak[2]
			if style == "hit" then
				table.insert(track.effects, { time = time, type = "flash", color = hi, alpha = 90, length = 0.22 })
				table.insert(track.effects, { time = time, type = "shake", power = 2.2, length = 0.32 })
			elseif style == "lens" then
				table.insert(track.effects, { time = time, type = "zoom", amount = 1.025, length = 0.28 })
				table.insert(track.effects, { time = time, type = "chroma", alpha = 0.65, length = 0.6 })
			elseif style == "wash" then
				table.insert(track.effects, { time = time, type = "vignette", color = accent, alpha = 38, length = 1.1 })
				table.insert(track.effects, { time = time, type = "grade", color = grade, length = 1.1 })
			end
		end

		local unique, seen = {}, {}
		for _, effect in ipairs(track.effects) do
			local key = istable(effect) and effect.type and tonumber(effect.time)
				and effect.type .. ":" .. math.floor(tonumber(effect.time) * 100 + 0.5) or nil
			if not key or not seen[key] then
				unique[#unique + 1] = effect
				if key then seen[key] = true end
			end
		end
		track.effects = unique
	end
end

--[[
============ ПОЛНЫЙ ГАЙД ПО LMS ============

КОГДА СТАРТУЕТ:
→ в раунде остаётся 1 выживший → начинается LMS
→ играет тема, идёт таймер = длине трека
→ выживший видит киллера через стены 5 сек (WH)
→ киллер видит выжившего 15 сек
→ трек кончился и выживший жив → победа выживших
→ выживший умер → победа киллеров

КАК ВЫБИРАЕТСЯ ТЕМА (приоритет):
1. pair  — точная пара (киллер + выживший) → их совместная тема
2. рандом из общих тем (chars = nil)
Парные темы НЕ попадают в общий рандом.
Режим переключается: P → "LMS: по персонажу" / "LMS: рандом"
(или convar hs2_lms_mode: 1 = приоритет персонажей, 0 = рандом)

ПОЛЯ ТРЕКА:
{
	name = "Bonetrousle",
	file = "music/lms/bonetrousle.ogg",
	duration = 90,
	volume = 0.8,
	lyric_font = "Tahoma",   -- имя установленного шрифта; "" = шрифт гейммода уже другой но можно поставить свой
	если закинуть в папку fonts то можно использовать свой шрифт (например, "MyFont")
	lyric_size = 34,         -- размер
	lyrics = {
		{ time = 3.2,  text = "первая строка",  duration = 2.5 },
		{ time = 6.0,  text = "вторая строка", duration = 3.0 },
	},
},
effects  — эффекты: { time = секунда, type = ..., ... } (срабатывают по времени трека,
           выключатель hs2_lms_visual_effects)
auto = false — оставить тему только для ручного выбора, исключить из авто-LMS.
theme    — своё оформление плашки LMS и строк песни (выключатель hs2_lms_themes):
	theme = {
		font = "Rubik Glitch",        -- шрифт плашки и строк: у каждого трека свой (content/resource/fonts,
		                              -- все с кириллицей и латиницей); можно и системный (Impact, Georgia, …)
		ink = { 12, 8, 10 },          -- тёмная заливка плашек
		accent = { 150, 14, 20 },     -- основной цвет (половина киллера, обод)
		hi = { 220, 40, 40 },         -- яркий акцент (значок VS, вспышки)
		paper = { 240, 232, 220 },    -- светлый цвет текста / половина выжившего
		fx = "glitch",                -- фон под артом, у каждого трека свой: sparks, embers, glitch, scan,
		                              -- rain, petals, stars, halftone, rays, pulse, hearts, bars, blood,
		                              -- comets, static, matrix, blades, hex, bubbles, spiral, pumpkins,
		                              -- fireflies, aurora, wisps, sonar
		textFx = "chroma",            -- почерк движения текста плашки: chroma, float, shake, neon, burn,
		                              -- wave, bounce, slice, flicker, jitter, sway, pulse, haunt
		enter = "drop",               -- как появляется название: slide, drop, zoom, type, rise
		bpm = 118,                    -- пульс плашек в такт музыке (0 = без пульса)
		lyric = { style = "punch", color = { 255, 90, 90 } }, -- стиль строк: fade, punch, rise, chars,
		                              -- sway, bounce, zoom, flicker (размер строк тянется за разрешением)
	},

ТИПЫ ЭФФЕКТОВ:
flash    — вспышка экрана:  color, alpha (0-255), length
shake    — тряска камеры:   power, length
vignette — цветная тонировка: color, alpha, length
zoom     — толчок камеры:   amount (1.05), length
chroma   — «выцветание»:    alpha (0-2), length
grade    — оттенок картинки: color = { r, g, b } (0..0.3), length
tension  — напряжение: края экрана темнеют и бьются как сердце, сверху падает пепел: length, power (0.2-1)
hero     — героический момент: лучи из верхних углов, тёплые края, искры по бокам: length, power, big = true (сильнее)
finale   — последние секунды: сердце бьётся всё чаще + искры: length, power
embers   — только искры по бокам: length, power
callout  — убрано в r24 (надписей в моменты песни больше нет)
confetti — старый тип, теперь короткий hero
надпись к tension / hero / finale: say = "hero" | "climax" | "tension" | "build" | "finale"
  (текст по роли: выживший / киллер / наблюдатель) или своя: text = { ru = "ДЕРЖИСЬ!", en = "HOLD ON!" }
моменты песни для каждого mp3 уже расставлены в lms_moments.lua (добавляются к effects трека)
цвет можно писать как { 255, 0, 0 }

МУЗЫКА НА ВЫДЕЛЕННОМ СЕРВЕРЕ:
→ mp3 кладёшь в gamemodes/hideandseek2/music/
→ режим сам раздаёт их игрокам (resource.AddFile)

CONVAR'Ы LMS (меняются в консоли/сервер.cfg):
hs2_lms_enabled               1/0 — включить LMS вообще
hs2_lms_mode                  1/0 — приоритет персонажей / рандом
hs2_lms_wh_interval            сек, период ВХ от момента включения
hs2_lms_wh_pulse_surv          сек, сколько выживший видит киллера
hs2_lms_wh_pulse_killer        сек, сколько киллер видит выжившего
hs2_lms_music_volume          громкость по умолчанию
hs2_lms_default_duration      длительность LMS в секундах, по умолчанию 100
hs2_lms_use_track_duration    1 = использовать duration из таблицы треков на сервере
hs2_lms_show_lyrics           1/0 — показывать слова
hs2_lms_visual_effects        1/0 — показывать эффекты

КАК ДОБАВИТЬ СВОЮ ТЕМУ:
1. Скопируй блок трека
2. Впиши свой file / chars или pair
3. Расставь lyrics и effects под свой трек по секундам
4. Перезапусти карту

]]