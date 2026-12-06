local assets = {
	"materials/gcal/logo.vmt",
	"materials/gcal/logo.vtf",
	"materials/gcal/pridelogo.vmt",
	"materials/gcal/pridelogo.vtf",
	"materials/gcal/squarelogo.vmt",
	"materials/gcal/squarelogo.vtf",
	"models/c_cusvmanipgrenade.mdl",
	"models/c_vmanip.mdl",
	"models/c_vmanipgrenade.mdl",
	"models/c_vmanipinteract.mdl",
	"models/c_vmaniplegs.mdl",
	"models/c_vmanipvault.mdl",
	"models/old/c_vmanip.mdl",
}

for _, path in ipairs(assets) do
	resource.AddFile(path)
end
