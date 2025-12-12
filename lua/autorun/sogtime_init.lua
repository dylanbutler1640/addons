SOGTime = SOGTime or {}

AddCSLuaFile("sogtime/shared/sh_config.lua")
AddCSLuaFile("sogtime/shared/sh_util.lua")
AddCSLuaFile("sogtime/client/cl_menu.lua")

include("sogtime/shared/sh_config.lua")
include("sogtime/shared/sh_util.lua")

if SERVER then
    include("sogtime/server/sv_data.lua")
    include("sogtime/server/sv_net.lua")
else
    include("sogtime/client/cl_menu.lua")
end
