--[[
Downloads timeout.lua from the repository, compiles it, and returns the timeout function.
]]

local url = "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/refs/heads/main/Async/timeout/timeout.lua"

assert(game and type(game.HttpGet) == "function",
    "timeoutLoader: game:HttpGet is not available")

local downloaded, source = pcall(function()
    return game:HttpGet(url)
end)

assert(downloaded and type(source) == "string" and #source > 0,
    "timeoutLoader: could not download timeout.lua")

local compile = loadstring or load

assert(type(compile) == "function",
    "timeoutLoader: loadstring or load is not available")

local chunk, compileError = compile(source)

assert(type(chunk) == "function",
    tostring(compileError or "timeoutLoader: compilation failed"))

local loaded, timeout = pcall(chunk)

assert(loaded and type(timeout) == "function",
    "timeoutLoader: could not initialize timeout.lua")

return timeout
