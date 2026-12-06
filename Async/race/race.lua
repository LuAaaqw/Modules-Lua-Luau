--!strict

--[[
Runs multiple callbacks concurrently and returns the result of the first callback
that completes.

API:
    race(callbacks, ...)

Successful completion returns true followed by all callback return values.
An error completion returns false followed by the error message.
]]

type PackedValues = {
    [number]: any,
    n: number,
}

type RaceWinner = {
    index: number,
    outcome: PackedValues,
}

--[[
Packs values while retaining the number of returned values, including trailing nils.

@param ... any
@return PackedValues
]]
local function packValues(...: any): PackedValues
    return {
        n = select("#", ...),
        ...,
    }
end

--[[
Creates a readable error string and includes a traceback when debug.traceback exists.

@param err any
@return string
]]
local function getTraceback(err: any): string
    local message = tostring(err)

    if debug and type(debug.traceback) == "function" then
        local ok, traceback = pcall(debug.traceback, message, 2)

        if ok and type(traceback) == "string" then
            return traceback
        end
    end

    return message
end

--[[
Attempts to cancel a scheduled thread without allowing cancellation errors to escape.

@param threadHandle thread?
@return ()
]]
local function cancelThread(threadHandle: thread?): ()
    if threadHandle == nil or type(task.cancel) ~= "function" then
        return
    end

    pcall(task.cancel, threadHandle)
end

--[[
Validates that callbacks is a non-empty, dense array containing only functions.

@param callbacks table
@return number Number of callbacks.
]]
local function validateCallbacks(callbacks: { any }): number
    assert(type(callbacks) == "table", "race: callbacks must be a table")

    local count = 0

    for key in pairs(callbacks) do
        assert(
            type(key) == "number"
                and key >= 1
                and key % 1 == 0,
            "race: callbacks must be an array with positive integer indices"
        )

        count += 1
    end

    assert(count > 0, "race: callbacks must contain at least one function")
    assert(count == #callbacks, "race: callbacks must be a dense array")

    for index = 1, count do
        assert(
            type(callbacks[index]) == "function",
            string.format("race: callbacks[%d] must be a function", index)
        )
    end

    return count
end

--[[
Schedules every callback and waits for the first successful or failed completion.

@param callbacks { (...any) -> ...any } Non-empty array of callback functions.
@param ... any Arguments forwarded to every callback.
@return boolean true when the winning callback returned normally; false when it errored.
@return ...any Winning callback values, or the winning error message.
]]
local function race(callbacks: { any }, ...: any): (boolean, ...any)
    local count = validateCallbacks(callbacks)
    local scheduler = task

    assert(type(scheduler) == "table", "race: task library is not available")
    assert(type(scheduler.spawn) == "function", "race: task.spawn is not available")
    assert(type(scheduler.wait) == "function", "race: task.wait is not available")

    local arguments = packValues(...)
    local winner: RaceWinner? = nil
    local threads: { [number]: thread? } = {}

    -- task.defer queues all contestants before they begin when it is available.
    local useDefer = type(scheduler.defer) == "function"

    for index = 1, count do
        local currentIndex = index
        local callback = callbacks[currentIndex]

        local worker = function()
            if winner ~= nil then
                return
            end

            local outcome = packValues(xpcall(function()
                return callback(table.unpack(arguments, 1, arguments.n))
            end, getTraceback))

            if winner == nil then
                winner = {
                    index = currentIndex,
                    outcome = outcome,
                }
            end
        end

        if useDefer then
            threads[currentIndex] = scheduler.defer(worker)
        else
            threads[currentIndex] = scheduler.spawn(worker)
        end
    end

    while winner == nil do
        scheduler.wait()
    end

    local winningResult = winner :: RaceWinner

    for index = 1, count do
        if index ~= winningResult.index then
            cancelThread(threads[index])
        end
    end

    if winningResult.outcome[1] == true then
        return true, table.unpack(
            winningResult.outcome,
            2,
            winningResult.outcome.n
        )
    end

    return false, winningResult.outcome[2]
end

--[[
Runs the module's lightweight regression checks when the file is loaded.
Failures are reported with warn; the utility remains available for inspection.
]]
local function runSelfTests(): ()
    local passed = 0
    local failed = 0

    --[[
    Executes one self-test and records its result.

    @param name string Test name.
    @param callback () -> () Test body.
    @return ()
    ]]
    local function test(name: string, callback: () -> ()): ()
        local ok, err = pcall(callback)

        if ok then
            passed += 1
        else
            failed += 1
            warn("[race] FAIL:", name, err)
        end
    end

    test("selects the callback that completes first", function()
        local ok, value = race({
            function()
                task.wait(0.06)
                return "slow"
            end,
            function()
                task.wait(0.01)
                return "fast"
            end,
            function()
                task.wait(0.04)
                return "middle"
            end,
        })

        assert(ok == true)
        assert(value == "fast")
    end)

    test("preserves multiple return values and nils", function()
        local ok, first, second, third = race({
            function()
                return "alpha", nil, "gamma"
            end,
        })

        assert(ok == true)
        assert(first == "alpha")
        assert(second == nil)
        assert(third == "gamma")
    end)

    test("forwards arguments including nil", function()
        local ok, first, second, third = race({
            function(a, b, c)
                return a, b, c
            end,
        }, "alpha", nil, "gamma")

        assert(ok == true)
        assert(first == "alpha")
        assert(second == nil)
        assert(third == "gamma")
    end)

    test("reports the first callback error", function()
        local ok, err = race({
            function()
                task.wait(0.01)
                error("RACE_TEST_EXPECTED_ERROR")
            end,
            function()
                task.wait(0.08)
                return "late success"
            end,
        })

        assert(ok == false)
        assert(type(err) == "string")
        assert(string.find(err, "RACE_TEST_EXPECTED_ERROR", 1, true) ~= nil)
    end)

    test("returns false as a normal callback value", function()
        local ok, value = race({
            function()
                return false
            end,
        })

        assert(ok == true)
        assert(value == false)
    end)

    test("rejects a non-table argument", function()
        local ok = pcall(race, "not a table")
        assert(ok == false)
    end)

    test("rejects an empty callback array", function()
        local ok = pcall(race, {})
        assert(ok == false)
    end)

    test("rejects non-function entries", function()
        local ok = pcall(race, {
            function()
                return "valid"
            end,
            true,
        })

        assert(ok == false)
    end)

    test("rejects sparse callback arrays", function()
        local callbacks = {
            [1] = function()
                return "first"
            end,
            [3] = function()
                return "third"
            end,
        }

        local ok = pcall(race, callbacks)
        assert(ok == false)
    end)

    test("attempts to cancel losing callbacks", function()
        if type(task.cancel) ~= "function" then
            return
        end

        local loserFinished = false

        local ok, value = race({
            function()
                task.wait(0.01)
                return "winner"
            end,
            function()
                task.wait(0.08)
                loserFinished = true
                return "loser"
            end,
        })

        assert(ok == true)
        assert(value == "winner")

        task.wait(0.1)
        assert(loserFinished == false)
    end)

    test("does not share state between calls", function()
        local firstOk, firstValue = race({
            function()
                return "first call"
            end,
        })

        local secondOk, secondValue = race({
            function()
                return "second call"
            end,
        })

        assert(firstOk == true and firstValue == "first call")
        assert(secondOk == true and secondValue == "second call")
    end)

    print(string.format("[race] self-tests: %d passed, %d failed", passed, failed))
end

runSelfTests()

return race
