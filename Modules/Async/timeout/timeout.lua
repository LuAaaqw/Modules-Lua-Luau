--!strict

local unpackValues = table.unpack or unpack

local function packValues(...)
    return {
        n = select("#", ...),
        ...
    }
end

local function getTraceback(err)
    local message = tostring(err)

    if debug and type(debug.traceback) == "function" then
        local ok, trace = pcall(debug.traceback, message, 2)

        if ok and type(trace) == "string" then
            return trace
        end
    end

    return message
end

--- Runs a callback with a time limit.
--- @param callback function Function to execute.
--- @param timeoutMs number Maximum execution time in milliseconds.
--- @param ... any Arguments passed to callback.
--- @return ... On success, returns all callback values. On timeout returns nil, "TIMEOUT". On callback error returns nil, error.
--- @example local value, err = timeout(function() return "done" end, 1000)
local function timeout(callback, timeoutMs, ...)
    assert(type(callback) == "function", "timeout: callback must be a function")
    assert(type(timeoutMs) == "number", "timeout: duration must be a number")
    assert(timeoutMs == timeoutMs, "timeout: duration cannot be NaN")
    assert(timeoutMs >= 0 and timeoutMs < math.huge,
        "timeout: duration must be finite and non-negative")
    assert(type(task) == "table", "timeout: task library is not available")
    assert(type(task.spawn) == "function", "timeout: task.spawn is not available")
    assert(type(task.delay) == "function", "timeout: task.delay is not available")
    assert(type(task.wait) == "function", "timeout: task.wait is not available")

    if timeoutMs == 0 then
        return nil, "TIMEOUT"
    end

    local args = packValues(...)
    local settled = false
    local timedOut = false
    local packedResult = nil
    local workerThread = nil
    local timerThread = nil

    timerThread = task.delay(timeoutMs / 1000, function()
        if settled then
            return
        end

        settled = true
        timedOut = true

        if workerThread ~= nil and type(task.cancel) == "function" then
            pcall(task.cancel, workerThread)
        end
    end)

    workerThread = task.spawn(function()
        local result = packValues(xpcall(function()
            return callback(unpackValues(args, 1, args.n))
        end, getTraceback))

        if settled then
            return
        end

        packedResult = result
        settled = true

        if timerThread ~= nil and type(task.cancel) == "function" then
            pcall(task.cancel, timerThread)
        end
    end)

    while not settled do
        task.wait()
    end

    if timedOut then
        return nil, "TIMEOUT"
    end

    if packedResult == nil then
        return nil, "UNKNOWN_ERROR"
    end

    if packedResult[1] ~= true then
        return nil, packedResult[2]
    end

    return unpackValues(packedResult, 2, packedResult.n)
end

return timeout
