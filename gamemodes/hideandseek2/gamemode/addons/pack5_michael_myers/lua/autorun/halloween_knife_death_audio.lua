-- Keep the paired performance; suppress the engine's second death voice.
-- Author: crei.k
if SERVER then AddCSLuaFile()end
local function marked(e)
 return IsValid(e) and e:GetNW2Float("HK.FinisherDeathUntil",0)>CurTime()
end
hook.Add("PlayerDeathSound","HalloweenKnife.ExecutionDeathVoice",function(p)
 if marked(p)then return true end
end)
hook.Add("EntityEmitSound","HalloweenKnife.ExecutionDeathVoice",function(data)
 if not marked(data.Entity)then return end
 local path=string.lower(data.SoundName or "")
 local original=string.lower(data.OriginalSoundName or "")
 -- Our recorded screams, impacts and choking must continue normally.
 if string.find(path,"halloween/",1,true) or string.find(original,"halloween/",1,true)then return end
 local name=path.." "..original
 if data.Channel==CHAN_VOICE or string.find(name,"death",1,true)
  or string.find(name,"die",1,true) or string.find(name,"pain",1,true)then return false end
end)
if SERVER then
 hook.Add("CreateEntityRagdoll","HalloweenKnife.ExecutionDeathVoice",function(owner,rag)
  if marked(owner) and IsValid(rag)then rag:SetNW2Float("HK.FinisherDeathUntil",owner:GetNW2Float("HK.FinisherDeathUntil",0))end
 end)
end
