-- FaultLens GitHub loader v0.4.0
-- Fetches the production module from the repository's raw file URL.

local v1 = "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/main/Modules/FaultLens/FaultLens.lua"

if type(game) ~= "userdata" and type(game) ~= "table" then
    error("[FaultLens Loader] game is unavailable in this environment.", 0)
end

local v2 = game.HttpGet
if type(v2) ~= "function" then
    error("[FaultLens Loader] game:HttpGet() is unavailable.", 0)
end

local v3, v4 = pcall(function()
    return game:HttpGet(v1)
end)

if not v3 then
    error("[FaultLens Loader] GitHub download failed: " .. tostring(v4), 0)
end

if type(v4) ~= "string" or v4 == "" then
    error("[FaultLens Loader] GitHub returned an empty response.", 0)
end

local v5 = loadstring
if type(v5) ~= "function" then
    error("[FaultLens Loader] loadstring() is unavailable.", 0)
end

local v6, v7, v8 = pcall(
    v5,
    v4,
    "@FaultLens.lua"
)

if not v6 then
    error("[FaultLens Loader] Module compilation raised an error: " .. tostring(v7), 0)
end

if type(v7) ~= "function" then
    error("[FaultLens Loader] Module compilation failed: " .. tostring(v8 or v7), 0)
end

local v9, v10 = pcall(v7)
if not v9 then
    error("[FaultLens Loader] Module initialization failed: " .. tostring(v10), 0)
end

if type(v10) ~= "table" or v10.VERSION ~= "0.4.0" then
    error("[FaultLens Loader] GitHub file did not return the expected FaultLens v0.4.0 API.", 0)
end

local v11 = _G
if type(getgenv) == "function" then
    local v12, v13 = pcall(getgenv)
    if v12 and type(v13) == "table" then
        v11 = v13
    end
end

v11.FaultLens = v10

if type(print) == "function" then
    print("[FaultLens] v" .. v10.VERSION .. " loaded from GitHub")
end

return v10
