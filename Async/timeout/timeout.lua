--!strict

--[[
Runs a callback with a maximum execution time.

API:
    timeout(callback, timeoutMs, ...)

The timeout is expressed in milliseconds. Callback arguments and all successful
return values are forwarded. A timeout returns nil, "TIMEOUT"; a callback error
returns nil, errorMessage.
]]

type PackedValues = {
    [number]: any,
    n: number,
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
Runs callback asynchronously and waits for either completion or the timeout.

@param callback (...any) -> ...any Function to execute.
@param timeoutMs number Maximum execution time in milliseconds; must be finite and non-negative.
@param ... any Arguments forwarded to callback.
@return ...any Callback return values on success; nil, "TIMEOUT" on timeout; nil, error on failure.
]]
local function timeout(
    callback: (...any) -> ...any,
    timeoutMs: number,
    ...: any
): ...any
    assert(type(callback) == "function", "timeout: callback must be a function")
    assert(
        type(timeoutMs) == "number"
            and timeoutMs == timeoutMs
            and timeoutMs >= 0
            and timeoutMs < math.huge,
        "timeout: timeoutMs must be a finite non-negative number"
    )

    local scheduler = task

    assert(type(scheduler) == "table", "timeout: task library is not available")
    assert(type(scheduler.spawn) == "function", "timeout: task.spawn is not available")
    assert(type(scheduler.delay) == "function", "timeout: task.delay is not available")
    assert(type(scheduler.wait) == "function", "timeout: task.wait is not available")

    local arguments = packValues(...)
    local completed = false
    local timedOut = false
    local callbackResult: PackedValues = { n = 0 }
    local callbackThread: thread? = nil

    callbackThread = scheduler.spawn(function()
        local result = packValues(xpcall(function()
            return callback(table.unpack(arguments, 1, arguments.n))
        end, getTraceback))

        if completed then
            return
        end

        callbackResult = result
        completed = true
    end)

    local timerThread: thread? = scheduler.delay(timeoutMs / 1000, function()
        if completed then
            return
        end

        timedOut = true
        completed = true
        cancelThread(callbackThread)
    end)

    while not completed do
        scheduler.wait()
    end

    cancelThread(timerThread)

    if timedOut then
        return nil, "TIMEOUT"
    end

    if callbackResult[1] ~= true then
        return nil, callbackResult[2]
    end

    return table.unpack(callbackResult, 2, callbackResult.n)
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
            warn("[timeout] FAIL:", name, err)
        end
    end

    test("returns a single value", function()
        local value = timeout(function()
            return "done"
        end, 500)

        assert(value == "done")
    end)

    test("preserves multiple return values and nils", function()
        local first, second, third = timeout(function()
            return "alpha", nil, "gamma"
        end, 500)

        assert(first == "alpha")
        assert(second == nil)
        assert(third == "gamma")
    end)

    test("forwards callback arguments including nil", function()
        local first, second, third = timeout(function(a, b, c)
            return a, b, c
        end, 500, "alpha", nil, "gamma")

        assert(first == "alpha")
        assert(second == nil)
        assert(third == "gamma")
    end)

    test("supports yielding callbacks", function()
        local value = timeout(function()
            task.wait(0.01)
            return "yielded"
        end, 500)

        assert(value == "yielded")
    end)

    test("returns false values without treating them as errors", function()
        local value = timeout(function()
            return false
        end, 500)

        assert(value == false)
    end)

    test("reports callback errors", function()
        local value, err = timeout(function()
            error("TIMEOUT_TEST_EXPECTED_ERROR")
        end, 500)

        assert(value == nil)
        assert(type(err) == "string")
        assert(string.find(err, "TIMEOUT_TEST_EXPECTED_ERROR", 1, true) ~= nil)
    end)

    test("returns TIMEOUT when the limit expires", function()
        local value, err = timeout(function()
            task.wait(0.08)
            return "too late"
        end, 10)

        assert(value == nil)
        assert(err == "TIMEOUT")
    end)

    test("attempts to cancel a timed-out callback", function()
        if type(task.cancel) ~= "function" then
            return
        end

        local callbackFinished = false

        local value, err = timeout(function()
            task.wait(0.08)
            callbackFinished = true
        end, 10)

        assert(value == nil)
        assert(err == "TIMEOUT")

        task.wait(0.1)
        assert(callbackFinished == false)
    end)

    test("rejects a non-function callback", function()
        local ok = pcall(timeout, "not a function", 100)
        assert(ok == false)
    end)

    test("rejects a non-numeric timeout", function()
        local ok = pcall(timeout, function() end, "100")
        assert(ok == false)
    end)

    test("rejects a negative timeout", function()
        local ok = pcall(timeout, function() end, -1)
        assert(ok == false)
    end)

    test("rejects NaN", function()
        local ok = pcall(timeout, function() end, 0 / 0)
        assert(ok == false)
    end)

    test("rejects infinity", function()
        local ok = pcall(timeout, function() end, math.huge)
        assert(ok == false)
    end)

    test("supports a zero-millisecond timeout", function()
        local value, err = timeout(function()
            return "immediate"
        end, 0)

        assert((value == "immediate") or (value == nil and err == "TIMEOUT"))
    end)

    test("can be called repeatedly", function()
        local first = timeout(function()
            return 10
        end, 500)

        local second = timeout(function()
            return 20
        end, 500)

        assert(first == 10)
        assert(second == 20)
    end)

    print(string.format("[timeout] self-tests: %d passed, %d failed", passed, failed))
end

runSelfTests()

return timeout
