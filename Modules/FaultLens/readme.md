
# FaultLens v0.4.0

FaultLens is a Lua/Luau source-analysis and runtime-diagnostic module. This production package contains the module, a GitHub Raw URL loader, and this documentation. The production module excludes the self-test suite and the intentional-error demonstration.

## Repository placement

Add these files to the public repository at:

- `Modules/FaultLens/FaultLens.lua`
- `Modules/FaultLens/Loader.lua`

Repository:

`https://github.com/LuAaaqw/Modules-Lua-Luau`

The loader downloads this exact Raw URL:

`https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/main/Modules/FaultLens/FaultLens.lua`

The URL will work after `FaultLens.lua` has been committed to that path on the `main` branch.

## Loader

Run this in an Executor that supports `game:HttpGet` and `loadstring`:

```lua
local FaultLens = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/main/Modules/FaultLens/FaultLens.lua"
))()
```

Or use the included `Loader.lua`, which downloads the module, checks compilation and initialization, verifies the version, and publishes the API as `getgenv().FaultLens` when `getgenv` is available (otherwise `_G.FaultLens`).

```lua
loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/LuAaaqw/Modules-Lua-Luau/main/Modules/FaultLens/Loader.lua"
))()

local FaultLens = getgenv().FaultLens
```

The second example works after both files have been committed to `Modules/FaultLens/`. If only `FaultLens.lua` is uploaded, execute the first snippet or keep a local copy of `Loader.lua`.

## Source readability protection

This distribution renames local variables, helper-function bindings, loop variables, and function parameters to short identifiers (`v1`, `v2`, and so on). Public API field names such as `AnalyzeSource`, `Protect`, and `CheckSource` remain unchanged. The source keeps its normal formatting and control flow. This is only light identifier obfuscation: anyone who downloads the raw Lua file can still inspect or reconstruct its behavior; it is not encryption or a strong anti-decompilation mechanism.

## Main API

### `FaultLens.AnalyzeSource(source, options)`

Runs static, heuristic analysis over source text. It checks delimiter matching and can optionally inspect block structure and likely undefined global function calls.

```lua
local findings = FaultLens.AnalyzeSource(source, {
    CheckBlocks = true,
    StrictGlobals = true,
    Globals = { "getgenv", "readfile", "writefile" },
})
```

Static findings are hints, not a complete Lua/Luau parser. Real syntax validation is handled by the host compiler when available.

### `FaultLens.CheckSource(source, chunkName, options)`

Compiles source without executing it and returns a result table. `Status` may be `READY`, `PASS_WITH_WARNINGS`, `BLOCKED`, or `UNVERIFIED`.

### `FaultLens.LoadString(source, chunkName, options)`

LoadString-compatible helper. On success it returns `chunk, nil, result`; on failure it returns `nil, formattedDiagnostic, result`.

### `FaultLens.Protect(label, callback, source)`

Runs a callback under `xpcall`. On success it returns `true` followed by all callback return values. On failure it returns `false, report, formattedDiagnostic`.

```lua
local source = [[
local function readPlayerName(player)
    return player.Name
end

return readPlayerName(nil)
]]

local chunk, compileDiagnostic = FaultLens.LoadString(source, "MyScript.lua")
if not chunk then
    error(compileDiagnostic, 0)
end

local ok, report, diagnostic = FaultLens.Protect("MyScript.lua", chunk, source)
if not ok then
    error(diagnostic, 0) -- raises the report as an error instead of warn()
end
```

`Protect` catches an error at the callback boundary. It cannot resume execution from the failed line inside that callback.

### `FaultLens.Execute(source, chunkName, options)`

Compiles and executes source under an error boundary. Use this only for source you trust. Unlike `CheckSource`, this method executes the chunk.

### `FaultLens.Analyze(errorValue, source, fallbackFile, options)`

Builds a structured report with location, classification, source context, confidence, likely cause, suggestions, and static findings.

### `FaultLens.Format(report)` and `FaultLens.Diagnose(...)`

`Format` converts a report into readable text. `Diagnose` returns both the structured report and formatted text.

### `FaultLens.WrapLoadString(compiler, printDiagnostics)`

Creates a compiler wrapper. Set `printDiagnostics` to `false` to suppress its optional `warn`/`print` output; the wrapper still returns the compile result and formatted diagnostic as return values.

### `FaultLens.CheckArguments(functionName, args, signature)`

Validates a caller-supplied argument count/type contract. Pass a packed argument table with `n` when nil arguments must be preserved.

### `FaultLens.GetCoverage()`

Returns a description of supported diagnostic categories and their limitations.

## Limitations

- Exact runtime line reporting depends on the executor/runtime supplying usable error locations or traceback information.
- FaultLens classifies common runtime error messages; it cannot infer every root cause from an error string alone.
- Static checks for block structure, undefined globals, lifecycle, and resource cleanup are heuristic. Review findings manually.
- It does not provide a complete Roblox API schema, prove logic correctness, detect every race condition, or replace profiling.
- A successful compile check does not prove that the script will work correctly at runtime.
- `Execute` runs supplied source. Prefer `CheckSource` plus `Protect` when you need explicit control over compilation and execution.

## Version

`0.4.0`
