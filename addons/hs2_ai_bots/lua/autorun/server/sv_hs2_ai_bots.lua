-- HS2 AI Bots V21 | separate server addon, no gamemode overrides.
if not SERVER or engine.ActiveGamemode() ~= "hideandseek2" then return end
-- Each chunk has the same private namespace; no AI helpers leak into _G.
local ctx=setmetatable({}, {__index=_G})
local modules={
    "01_core",
    "02_perception",
    "03_geometry",
    "04_navigation",
    "05_tactics",
    "06_classes",
    "07_stamina",
    "08_abilities",
    "09_doors",
    "27_gate_jump",
    "19_door_cross",
    "21_path_follow",
    "22_open_door",
    "20_escape",
    "10_steering",
    "11_recovery",
    "12_spawns",
    "17_strategy",
    "18_combat",
    "23_exploration",
    "25_reveal",
    "26_escape_route",
    "28_nav_heat",
    "29_senses",
    "31_director",
    "13_brain",
    "14_runtime",
    "15_input",
    "16_commands",
    "24_debug_visual",
    "30_profiler",
}
-- Compile all modules before registering any hooks.
local chunks={}
for i,name in ipairs(modules) do
    local fn=CompileFile("hs2_ai_bots/"..name..".lua")
    if type(fn)~="function" then error("HS2 AI V21: cannot compile "..name) end
    setfenv(fn,ctx); chunks[i]=fn
end
for i,fn in ipairs(chunks) do fn() end
print("[HS2 AI] V21 modular server addon loaded")
