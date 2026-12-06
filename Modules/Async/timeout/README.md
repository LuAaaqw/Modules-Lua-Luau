# timeout

Run a function with a maximum execution time.

## Files

- `timeout.lua` — timeout function.
- `timeoutLoader.lua` — downloads and loads the function from GitHub.

## Load

```lua
local timeout = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/refs/heads/main/Modules/Async/timeout/timeoutLoader.lua"
))()
```

## Usage

```lua
local result, err = timeout(function()
    task.wait(0.5)
    return "completed"
end, 1000)

if err == "TIMEOUT" then
    warn("Operation timed out")
elseif err ~= nil then
    warn("Operation failed:", err)
else
    print(result)
end
```

## API

```lua
timeout(callback, timeoutMs, ...)
```

- `callback`: function to execute.
- `timeoutMs`: time limit in milliseconds.
- `...`: arguments forwarded to the callback.

On success, all callback return values are forwarded. If the time limit expires, the function returns `nil, "TIMEOUT"`. If the callback throws an error, it returns `nil, error`.

## Cancellation behavior

When the time limit expires, the module attempts to cancel the worker using `task.cancel`, when available. Cancellation is best-effort. A callback that blocks the scheduler without yielding cannot be interrupted by this timer.

## Requirements

A Luau environment that provides `task.spawn`, `task.delay`, and `task.wait`. Remote loading additionally requires `game:HttpGet` and `loadstring` or `load`.
