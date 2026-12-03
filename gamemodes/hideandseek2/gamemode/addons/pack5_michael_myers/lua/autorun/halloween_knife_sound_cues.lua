if SERVER then
 AddCSLuaFile();util.AddNetworkString("HK.SoundCue")
 function HalloweenKnifePlaySound(e,path,level,pitch,volume,channel,stop)
  if not IsValid(e)then return end
  net.Start("HK.SoundCue");net.WriteEntity(e);net.WriteString(path);net.WriteUInt(level or 75,9);net.WriteUInt(pitch or 100,8);net.WriteFloat(volume or 1);net.WriteInt(channel or CHAN_AUTO,8);net.WriteBool(stop or false)
  local recipients=RecipientFilter();recipients:AddPAS(e:GetPos());local owner=e:GetOwner();if IsValid(owner) and owner:IsPlayer()then recipients:AddPlayer(owner)end;if e:IsPlayer()then recipients:AddPlayer(e)end
  net.Send(recipients)
  hook.Run("HalloweenKnife.SoundSent",{SoundName=path,Entity=e,Stop=stop or false})
 end
else
 net.Receive("HK.SoundCue",function()
  local e=net.ReadEntity();local path=net.ReadString();local level=net.ReadUInt(9);local pitch=net.ReadUInt(8);local volume=net.ReadFloat();local channel=net.ReadInt(8);local stop=net.ReadBool()
  if not IsValid(e) or not string.StartWith(path,"halloween/")then return end
  if channel == CHAN_VOICE and string.StartWith(path, "halloween/combat/") then
   level = e == LocalPlayer() and 55 or 68
   volume = e == LocalPlayer() and 0.27 or 0.48
  end
  if stop then e:StopSound(path)else e:EmitSound(path,level,pitch,volume,channel)end
 end)
end
