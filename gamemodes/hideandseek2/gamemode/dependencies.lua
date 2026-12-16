HS2_DEPS = {
	{
		id = "pillbase",
		name = "tewg's enhanced parakeets pill pack base",
		url = "https://steamcommunity.com/sharedfiles/filedetails/?id=3651773302",
		kind = "required",
		check = function()
			if type(pk_pills) == "table" and (isfunction(pk_pills.apply) or isfunction(pk_pills.getMappedEnt)) then
				return true
			end

			return false
		end
	},
	{
		id = "pillpacks",
		name = "[PILL PACK] tewg's edited pill collection FIXED",
		url = "https://steamcommunity.com/sharedfiles/filedetails/?id=3769750508",
		kind = "recommended",
		check = function()
			if not pk_pills or not isfunction(pk_pills.getPillTable) then return false end
			for _, name in ipairs({"pill_exemod", "pill_EYXmod", "pill_onimod"}) do
				if not pk_pills.getPillTable(name) then return false end
			end
			return true
		end
	}
}

function HS2_MissingDeps()
	local missing = {}

	for _, dep in ipairs(HS2_DEPS) do
		local ok, res = pcall(dep.check)

		if not ok or not res then
			table.insert(missing, dep)
		end
	end

	return missing
end

concommand.Add("hs2_deps", function()
	for _, dep in ipairs(HS2_DEPS) do
		local ok, res = pcall(dep.check)

		print("[HS2] dep " .. dep.id .. " = " .. tostring(ok and res or false))
	end
end)