# race

Runs multiple callbacks concurrently and returns the result of the first callback that completes.

## Files

- **race.lua** — the race function.
- **raceLoader.lua** — downloads and loads the function from GitHub.

## Loading

### Using the loader

~~~lua
local race = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/refs/heads/main/Async/race/raceLoader.lua"
))()
~~~

### Loading the function directly

~~~lua
local race = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/refs/heads/main/Async/race/race.lua"
))()
~~~

## API

~~~lua
race(callbacks, ...)
~~~

| Parameter | Description |
|---|---|
| **callbacks** | Non-empty, dense array of callback functions. |
| **...** | Arguments forwarded to every callback. |

## Usage

~~~lua
local ok, result = race({
    function()
        task.wait(2)
        return "First"
    end,

    function()
        task.wait(0.5)
        return "Second"
    end,

    function()
        task.wait(1)
        return "Third"
    end,
})

if ok then
    print("Winner:", result)
else
    warn("Winning callback failed:", result)
end
~~~

The example returns true and "Second" because that callback completes first.

## Return behavior

- The first callback to finish normally returns true followed by all of its return values.
- The first callback to throw an error returns false followed by its error message.
- Multiple return values and nil values are preserved.
- A callback error is treated as a completed contestant; the function does not wait for a later successful callback.

## Cancellation behavior

After a winner is selected, the module attempts to cancel all other scheduled callbacks using task.cancel, when available. Cancellation is best-effort. If cancellation is unavailable, losing callbacks may continue running, but their results are ignored.

The module uses task.defer to queue contestants before they start when that scheduler function is available. It falls back to task.spawn otherwise.

## Requirements

A Luau environment that provides task.spawn and task.wait. Remote loading additionally requires game:HttpGet and loadstring or load.

The module runs its embedded regression checks when loaded.
