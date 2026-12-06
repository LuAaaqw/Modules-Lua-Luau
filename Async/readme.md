# Async

A collection of independent asynchronous utilities for Lua/Luau.

The Async directory is located at the repository root, next to Modules. Each utility has its own directory containing the function, a remote loader, and its own README.

## Structure

~~~text
Async/
├── readme.md
├── timeout/
│   ├── timeout.lua
│   ├── timeoutLoader.lua
│   └── readme.md
└── race/
    ├── race.lua
    ├── raceLoader.lua
    └── readme.md
~~~

## Available utilities

| Utility | Purpose | Main return contract |
|---|---|---|
| [timeout](timeout/readme.md) | Runs one callback with a maximum execution time. | Callback values; **nil, "TIMEOUT"** on timeout; **nil, error** on callback failure. |
| [race](race/readme.md) | Runs callbacks concurrently and returns the first completion. | **true, ...values** on success; **false, error** when the winning callback fails. |

## Design

- Each utility is an independent Lua file that returns one function.
- No global tables are modified and no monkey-patching is performed.
- Each utility includes a small regression test block that runs when the file is loaded.
- Each utility has a dedicated loader and usage documentation.
- Scheduler cancellation is best-effort and depends on the availability of task.cancel.

## Requirements

The modules target Roblox Luau environments with the task scheduler. Remote loaders additionally require game:HttpGet and loadstring or load.

## Notes

These modules are asynchronous helpers, not a task scheduler replacement. A callback that blocks the scheduler without yielding cannot be interrupted by a timeout. Cancellation behavior depends on the runtime.
