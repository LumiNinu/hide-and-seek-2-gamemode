HalloweenKnifeChaseActive=false
net.Receive("myers/knife/chase-state",function()HalloweenKnifeChaseActive=net.ReadBool()end)
hook.Add("InitPostEntity","myers/knife/chase-ready",function()
 net.Start("myers/knife/chase-ready");net.SendToServer()
end)
hook.Add("PreCleanupMap","myers/knife/chase-reset",function()HalloweenKnifeChaseActive=false end)
