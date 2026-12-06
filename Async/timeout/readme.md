# timeout

Runs a callback with a maximum execution time.

## Files

- **timeout.lua** — the timeout function.
- **timeoutLoader.lua** — downloads and loads the function from GitHub.

## Loading

### Using the loader

~~~lua
local timeout = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/refs/heads/main/Async/timeout/timeoutLoader.lua"
))()
~~~

### Loading the function directly

~~~lua
local timeout = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/refs/heads/main/Async/timeout/timeout.lua"
))()
~~~

## API

~~~lua
timeout(callback, timeoutMs, ...)
~~~

| Parameter | Description |
|---|---|
| **callback** | Function to execute. |
| **timeoutMs** | Maximum execution time in milliseconds. Must be finite and non-negative. |
| **...** | Arguments forwarded to the callback. |

## Usage

~~~lua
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
~~~

Arguments and all return values are forwarded, including multiple values and nil values.

## Return behavior

- On success, returns all values returned by the callback.
- If the time limit expires, returns nil, "TIMEOUT".
- If the callback throws an error, returns nil, errorMessage.

## Cancellation behavior

When the time limit expires, the module attempts to cancel the worker using task.cancel, when available. Cancellation is best-effort. A callback that blocks the scheduler without yielding cannot be interrupted by this timer. If task.cancel is unavailable, the callback may continue running, but its late result is ignored.

## Requirements

A Luau environment that provides task.spawn, task.delay, and task.wait. Remote loading additionally requires game:HttpGet and loadstring or load.

The module runs its embedded regression checks when loaded.
