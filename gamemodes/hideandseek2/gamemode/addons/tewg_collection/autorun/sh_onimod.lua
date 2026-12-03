



if SERVER then
util.AddNetworkString( "ONIcustommessage" )
util.AddNetworkString("CreatePSludgeEffect2")

-- Credit to: https://steamcommunity.com/sharedfiles/filedetails/?id=1697376012
local ply = FindMetaTable( "Player" )
function ply:custommessage(...)
	local args = {...}
	
	net.Start( "ONIcustommessage" )
	net.WriteTable(args)
	net.Send(self)
end

end