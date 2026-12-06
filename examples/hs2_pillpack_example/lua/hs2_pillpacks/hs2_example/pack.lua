return {
	api = 1,
	name = "HS2 Example Pill Pack",
	settings = {
		pulse_cd = { default = 8, min = 1, max = 60, desc = "Watchman pulse cooldown in seconds" },
	},
	forms = {
		{
			id = "watchman",
			file = "forms/watchman.lua",
			character = {
				name = "Дозорный",
				name_en = "Watchman",
				desc = "Пример костюма с моделью Garry’s Mod. ПКМ подаёт звуковой сигнал.",
				desc_en = "An example costume using a Garry’s Mod model. RMB plays a sound cue.",
				price = 0,
				abilities = {
					{
						name = "ПКМ - сигнал",
						name_en = "RMB - pulse",
						desc = "Подаёт звуковой сигнал. Откат {hs2_pp_hs2_example__pulse_cd} с.",
						desc_en = "Plays a sound cue. Cooldown {hs2_pp_hs2_example__pulse_cd} s.",
					},
				},
			},
		},
	},
}
