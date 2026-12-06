return {
	model = "models/player/barney.mdl",
	health = 100,
	anims = { default = { idle = "idle_all_01", walk = "walk_all", run = "run_all" } },
	sounds = { pulse = "buttons/blip1.wav" },
	attack2 = {
		mode = "trigger",
		func = function(ply, pill)
			if not SERVER or HS2_KillerAbilityBlocked(ply, IN_ATTACK2) then return end
			local now = CurTime()
			if pill:GetNWFloat("HS2_ExamplePulseReady", 0) > now then return end
			local cooldown = HS2.PillPacks.GetSetting("hs2_example", "pulse_cd") or 8
			pill:SetNWFloat("HS2_ExamplePulseReady", now + cooldown)
			pill:PillSound("pulse")
		end,
	},
}
