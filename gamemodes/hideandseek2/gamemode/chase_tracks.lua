HS2_CHASE_TRACKS = {
	ambient = {
		files = {
			"content/sound/hs2/music/ambient/ambient_loop1.mp3",
			"content/sound/hs2/music/ambient/ambient_loop2.mp3", -- r16: ambient_loop3 (дубликат loop2) удалён
			"content/sound/hs2/music/ambient/ambient_loop3.mp3"
		},
		volume = 0.22,
		lobby = false,
		round = true
	},

	-- Майерс: своя атмосфера пака (шаги, дыхание, сталкеринг) - наша погоня и эмбиент ему не нужны
	Michael_Myers = {
		hear = { killer = false, chased = false },
	},
	Pumpkin_Rabbit = {
		layers = {
			"content/sound/hs2/music/chase/Pumpkin_L1.mp3",
			"content/sound/hs2/music/chase/Pumpkin_L2.mp3",
			"content/sound/hs2/music/chase/Pumpkin_L3.mp3"
		},
		chase = "content/sound/hs2/music/chase/Pumpkin_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Nosey = {
		layers = {
			"content/sound/hs2/music/chase/nosey_L1.mp3",
			"content/sound/hs2/music/chase/Nosey_L2.mp3",
			"content/sound/hs2/music/chase/Nosey_L3.mp3"
		},
		chase = "content/sound/hs2/music/chase/Nosey_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Bendy_RedRawn = {
		layers = {
			"content/sound/hs2/music/chase/PlaceHolderTerror1.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror2.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror3.ogg"
		},
		chase = "content/sound/hs2/music/chase/bendy_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	The_Witch_Sheep = {
		layers = {
			"content/sound/hs2/music/chase/PlaceHolderTerror1.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror2.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror3.ogg"
		},
		chase = "content/sound/hs2/music/chase/witch_sheep_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	The_Withered_Bon = {
		layers = {
			"content/sound/hs2/music/chase/PlaceHolderTerror1.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror2.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror3.ogg"
		},
		chase = "content/sound/hs2/music/chase/bon_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Ignited_Bonnie = { -- r17: пока общие слои + погоня Бона; свой трек — замени chase
		layers = {
			"content/sound/hs2/music/chase/PlaceHolderTerror1.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror2.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror3.ogg"
		},
		chase = "content/sound/hs2/music/chase/bon_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	The_Aka_Manto = {
		layers = {
			"content/sound/hs2/music/chase/aka_mantoL1.mp3",
			"content/sound/hs2/music/chase/aka_mantoL2.mp3",
			"content/sound/hs2/music/chase/aka_mantoL3.mp3"
		},
		chase = "content/sound/hs2/music/chase/aka_manto_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	The_Locust = {
		layers = {
			"content/sound/hs2/music/chase/locust_L1.mp3",
			"content/sound/hs2/music/chase/locust_L2.mp3",
			"content/sound/hs2/music/chase/locust_L3.mp3"
		},
		chase = "content/sound/hs2/music/chase/locust_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Sonic_EXE = {
		layers = {
			"content/sound/hs2/music/chase/exe_L1.mp3",
			"content/sound/hs2/music/chase/exe_L2.mp3",
			"content/sound/hs2/music/chase/exe_L3.mp3"
		},
		chase = "content/sound/hs2/music/chase/exe_chase.mp3", -- своего трека погони пока нет: впиши путь к .mp3/.ogg, когда появится
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Sonic_EYX = {
		layers = {
			"content/sound/hs2/music/chase/eyx_L1.mp3",
			"content/sound/hs2/music/chase/eyx_L2.mp3",
			"content/sound/hs2/music/chase/eyx_L3.mp3"
		},
		chase = "content/sound/hs2/music/chase/eyx_chase.mp3", -- своего трека погони пока нет: впиши путь к .mp3/.ogg, когда появится
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Ao_Oni = {
		layers = {
			"content/sound/hs2/music/chase/PlaceHolderTerror1.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror2.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror3.ogg"
		},
		chase = "content/sound/hs2/music/chase/chase_ao_oni.mp3", -- своего трека погони пока нет: впиши путь к .mp3/.ogg, когда появится
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Ignited_Bonnie = {
		layers = {
			"content/sound/hs2/music/chase/ignt_bon_L1.mp3",
			"content/sound/hs2/music/chase/ignt_bon_L2.mp3",
			"content/sound/hs2/music/chase/ignt_bon_L3.mp3"
		},
		chase = "content/sound/hs2/music/chase/ignt_bon_chase.mp3", -- своего трека погони пока нет: впиши путь к .mp3/.ogg, когда появится
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Herobrine = {
		layers = {
			"content/sound/hs2/music/chase/herobrine_L1.mp3",
			"content/sound/hs2/music/chase/herobrine_L2.mp3",
			"content/sound/hs2/music/chase/herobrine_L3.mp3"
		},
		chase = "content/sound/hs2/music/chase/herobrine_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	Indoraptor = {
		layers = {
			"content/sound/hs2/music/chase/PlaceHolderTerror1.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror2.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror3.ogg"
		},
		chase = "content/sound/hs2/music/chase/indoraptor_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
		}
	},
	killer_default = {
		layers = {
			"content/sound/hs2/music/chase/PlaceHolderTerror1.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror2.ogg",
			"content/sound/hs2/music/chase/PlaceHolderTerror3.ogg"
		},
		chase = "content/sound/hs2/music/chase/bon_chase.mp3",
		volume = 0.85,
		fade = 0.3,
		hear = {
			killer = true,
			chased = true,
			others = false
	    },
	}
}