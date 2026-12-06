--[[
Downloads race.lua from the repository, compiles it, and returns the race function.
]]

local url = "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/refs/heads/main/Async/race/race.lua"

assert(game and type(game.HttpGet) == "function",
    "raceLoader: game:HttpGet is not available")

local downloaded, source = pcall(function()
    return game:HttpGet(url)
end)

assert(downloaded and type(source) == "string" and #source > 0,
    "raceLoader: could not download race.lua")

local compile = loadstring or load

assert(type(compile) == "function",
    "raceLoader: loadstring or load is not available")

local chunk, compileError = compile(source)

assert(type(chunk) == "function",
    tostring(compileError or "raceLoader: compilation failed"))

local loaded, race = pcall(chunk)

assert(loaded and type(race) == "function",
    "raceLoader: could not initialize race.lua")

return race
