-- FaultLens v0.4.0
-- Runtime diagnostics and static source analysis for Lua 5.1+ / Luau.
-- Production module: self-test suite and demonstration code are not included.
-- Local identifiers are renamed in this distribution build; exported API fields are unchanged.
-- Load this file as a module; it returns the FaultLens API table.

-- FaultLens v0.4.0
-- Portable Lua 5.1+ / Luau source diagnostics.
-- Syntax validation uses the host's loadstring/load compiler and NEVER executes
-- the candidate chunk. Runtime diagnostics are available through Protect().

local v1 = {}

v1.VERSION = "0.4.0"


local v2 = {
    ["("] = ")",
    ["["] = "]",
    ["{"] = "}",
}

local v3 = {
    [")"] = "(",
    ["]"] = "[",
    ["}"] = "{",
}

local function v4(...)
    return { n = select("#", ...), ... }
end

local v5 = table.unpack or unpack

local function v6(v7)
    local v8 = {}
    local v9 = 1

    while true do
        local v10 = string.find(v7, "\n", v9, true)
        if not v10 then
            local v11 = string.sub(v7, v9)
            if #v11 > 0 or #v8 == 0 then
                table.insert(v8, (string.gsub(v11, "\r$", "")))
            end
            break
        end

        local v12 = string.sub(v7, v9, v10 - 1)
        table.insert(v8, (string.gsub(v12, "\r$", "")))
        v9 = v10 + 1
    end

    return v8
end

local function v13(v14)
    return (string.gsub(string.gsub(v14, "^%s+", ""), "%s+$", ""))
end

local function v15(v16)
    if type(v16) ~= "string" or v16 == "" then
        return "=(FaultLens source)"
    end
    if string.sub(v16, 1, 1) ~= "@" and string.sub(v16, 1, 1) ~= "=" then
        return "@" .. v16
    end
    return v16
end

local function v17(v18)
    if type(v18) == "function" then
        return v18, "custom compiler"
    end

    local v19 = {}
    if type(_G) == "table" then
        table.insert(v19, _G)
    end

    local v20 = getgenv
    if type(v20) == "function" then
        local v21, v22 = pcall(v20)
        if v21 and type(v22) == "table" then
            table.insert(v19, v22)
        end
    end

    local v23 = loadstring
    if type(v23) == "function" then
        return v23, "loadstring"
    end

    local v24 = load
    if type(v24) == "function" then
        return v24, "load"
    end

    for v25, v22 in ipairs(v19) do
        local v26 = rawget(v22, "loadstring")
        if type(v26) == "function" then
            return v26, "loadstring"
        end
    end

    for v25, v22 in ipairs(v19) do
        local v26 = rawget(v22, "load")
        if type(v26) == "function" then
            return v26, "load"
        end
    end

    return nil, "unavailable"
end

local function v27(v7, v28, v29)
    local v30, v31 = v17(v29)
    if not v30 then
        return nil, "No loadstring/load compiler is available in this environment.", v31
    end

    local v32 = v15(v28)
    local v21, v33, v34 = pcall(v30, v7, v32)

    -- Lua 5.1's `load` consumes a reader function rather than a string.
    -- Prefer the normal string form, then use a one-shot reader only if the
    -- host rejected the call shape itself (not when it rejected the source).
    if not v21 and v31 == "load" then
        local v35 = false
        local v36 = function()
            if v35 then
                return nil
            end
            v35 = true
            return v7
        end
        v21, v33, v34 = pcall(v30, v36, v32)
    end

    if not v21 then
        return nil, tostring(v33), v31
    end

    if type(v33) ~= "function" then
        return nil, tostring(v34 or v33 or "Compiler did not return a function."), v31
    end

    return v33, nil, v31
end

local function v37(v38)
    local v39 = nil
    local v40 = nil
    local v41 = nil

    for v42 in string.gmatch(v38, "[^\r\n]+") do
        local v43 = v13(v42)
        local v44 = string.lower(v43)

        if v43 ~= "" and v43 ~= "stack traceback:" and v39 == nil then
            v39 = v43
        end

        -- Runtime traceback frames are locations, not the actual error message.
        -- Some Lua versions format them as `in function <file:line>`.
        local v45 = string.find(v44, "in function <", 1, true) ~= nil
            or string.find(v44, "in local '", 1, true) ~= nil
            or string.find(v44, "in upvalue '", 1, true) ~= nil
            or string.find(v44, "in field '", 1, true) ~= nil
            or string.find(v44, "in main chunk", 1, true) ~= nil

        if not v45 then
            local v46, v47, v48, v49 = string.match(
                v43,
                "^(.-):(%d+):(%d+):%s*(.*)$"
            )

            if v46 and v47 and v48 then
                return v46, tonumber(v47), tonumber(v48), v49
            end

            v46, v47, v49 = string.match(v43, "^(.-):(%d+):%s*(.*)$")
            if v46 and v47 then
                local v50 = string.lower(v49 or "")
                local v51 = string.sub(v50, 1, 3) == "in "

                if not v51 then
                    return v46, tonumber(v47), nil, v49
                end

                if v40 == nil then
                    v40 = v46
                    v41 = tonumber(v47)
                end
            end

            v46, v47 = string.match(v43, "Script%s+['\"](.-)['\"],%s*Line%s+(%d+)")
            if v46 and v47 then
                return v46, tonumber(v47), nil, v39 or v43
            end

            v47 = string.match(v43, "^[^:]+:%s*Line%s+(%d+)")
            if v47 then
                return nil, tonumber(v47), nil, v39 or v43
            end
        else
            if v40 == nil then
                local v52, v53 = string.match(v43, "^in function <(.-):(%d+)>$")
                if v52 and v53 then
                    v40 = v52
                    v41 = tonumber(v53)
                end
            end
        end
    end

    return v40, v41, nil, v39 or v38
end

local function v54(v49)
    local v55 = string.lower(v49)
    local v56 = {}

    local function v57(v58, v59, v60, v61)
        return {
            Kind = v58,
            Code = v59,
            Cause = v60,
            Confidence = v61,
            Suggestions = v56,
        }
    end

    if string.find(v55, "expected identifier", 1, true) then
        table.insert(v56, "Проверь выражение перед указанным токеном: возможно, пропущено имя переменной, поле или значение.")
        table.insert(v56, "Если компилятор указывает на ')', ']' или '}', проверь аргумент или выражение непосредственно перед ним.")
        return v57("Syntax", "MissingIdentifier", "Компилятор ожидал идентификатор, но встретил другой токен.", "Высокая")
    end

    if string.find(v55, "expected 'end'", 1, true) or string.find(v55, 'expected "end"', 1, true) then
        table.insert(v56, "Найди ближайший незакрытый блок function, if, do, while или for перед указанной строкой.")
        table.insert(v56, "Добавь соответствующий end в месте завершения блока, предварительно проверив вложенность.")
        return v57("Syntax", "MissingEnd", "Компилятор ожидал end. Один из блочных операторов, вероятно, не закрыт.", "Высокая")
    end

    if string.find(v55, "expected ')'", 1, true) or string.find(v55, 'expected ")"', 1, true) then
        table.insert(v56, "Проверь вызов функции или группирующее выражение, начатое до указанной строки.")
        table.insert(v56, "Закрой вызов символом ')' после полного выражения; проверь запятые между аргументами.")
        return v57("Syntax", "MissingParen", "Компилятор ожидал закрывающую круглую скобку.", "Высокая")
    end

    if string.find(v55, "expected '}'", 1, true) or string.find(v55, 'expected "}"', 1, true) then
        table.insert(v56, "Проверь конструктор таблицы, открытый через '{', и закрой его после последнего поля.")
        table.insert(v56, "Проверь, что последнее поле таблицы содержит завершённое выражение.")
        return v57("Syntax", "MissingBrace", "Компилятор ожидал закрывающую фигурную скобку.", "Высокая")
    end

    if string.find(v55, "expected ']'", 1, true) or string.find(v55, 'expected "]"', 1, true) then
        table.insert(v56, "Проверь индексирование или ключ, открытый через '['.")
        table.insert(v56, "Добавь ']' после полного выражения индекса или ключа.")
        return v57("Syntax", "MissingBracket", "Компилятор ожидал закрывающую квадратную скобку.", "Высокая")
    end

    if string.find(v55, "expected 'then'", 1, true) or string.find(v55, 'expected "then"', 1, true) then
        table.insert(v56, "Проверь условие if/elseif и наличие then после полного условия.")
        return v57("Syntax", "MissingThen", "После условия if/elseif ожидалось then.", "Высокая")
    end

    if string.find(v55, "expected 'do'", 1, true) or string.find(v55, 'expected "do"', 1, true) then
        table.insert(v56, "Проверь заголовок while/for и наличие do перед телом цикла.")
        return v57("Syntax", "MissingDo", "После заголовка цикла ожидалось do.", "Высокая")
    end

    if string.find(v55, "got ')'", 1, true) or string.find(v55, "got '}'", 1, true) or string.find(v55, "got ']'", 1, true) then
        table.insert(v56, "Проверь токен непосредственно перед указанным закрывающим символом: выражение может быть пустым или преждевременно завершённым.")
        table.insert(v56, "Сверь парность скобок и проверь лишнюю запятую или оператор перед закрывающим символом.")
        return v57("Syntax", "UnexpectedCloser", "Компилятор встретил закрывающий символ там, где ожидал другой токен.", "Высокая")
    end

    if string.find(v55, "syntax error", 1, true) or string.find(v55, "unexpected symbol", 1, true) or string.find(v55, "incomplete statement", 1, true) or string.find(v55, "expected", 1, true) then
        table.insert(v56, "Проверь указанную строку и несколько строк выше: место, где парсер обнаружил ошибку, может быть не местом её возникновения.")
        table.insert(v56, "Проверь кавычки, (), [] и {}, а также пары if/end, function/end, do/end и repeat/until.")
        return v57("Syntax", "SyntaxError", "Компилятор обнаружил нарушение грамматики текущего Lua/Luau-диалекта.", "Средняя")
    end

    if string.find(v55, "attempt to index nil", 1, true) or string.find(v55, "attempt to index a nil", 1, true) then
        table.insert(v56, "Разбей цепочку обращений на промежуточные переменные и проверь каждую ссылку перед чтением свойства.")
        table.insert(v56, "Для необязательного объекта добавь проверку на nil; для появляющегося позже объекта дождись его создания.")
        return v57("Nil / Lifecycle", "NilIndex", "Код обратился к полю или индексу значения nil. Точную отсутствующую ссылку нужно установить по строке исходника.", "Высокая")
    end

    if string.find(v55, "attempt to call a nil value", 1, true) then
        table.insert(v56, "Проверь, что вызываемая переменная содержит функцию: выведи type(value) перед вызовом.")
        table.insert(v56, "Проверь имя функции, результат require и порядок инициализации модуля.")
        return v57("Nil / Scope", "NilCall", "Код попытался вызвать nil вместо функции.", "Высокая")
    end

    if string.find(v55, "attempt to perform arithmetic on a nil value", 1, true) then
        table.insert(v56, "Найди операнд, который может быть nil, и проверь его до арифметики.")
        table.insert(v56, "Проверь tonumber/результаты поиска и задай резервное значение только если оно корректно по смыслу.")
        return v57("Nil / Type", "NilArithmetic", "Арифметическая операция получила nil.", "Высокая")
    end

    if string.find(v55, "attempt to perform arithmetic", 1, true) then
        table.insert(v56, "Проверь типы обоих операндов через type() перед арифметической операцией.")
        table.insert(v56, "Если значение приходит строкой, используй tonumber и проверь, что результат не nil.")
        return v57("Type", "ArithmeticType", "Арифметическая операция получила значение неподходящего типа.", "Высокая")
    end

    if string.find(v55, "attempt to concatenate", 1, true) then
        table.insert(v56, "Проверь, что каждый операнд конкатенации не nil и имеет ожидаемый тип.")
        table.insert(v56, "Используй tostring только если преобразование соответствует смыслу данных.")
        return v57("Type", "ConcatenateType", "Операция конкатенации получила значение неподходящего типа.", "Высокая")
    end

    if string.find(v55, "attempt to compare", 1, true) then
        table.insert(v56, "Проверь типы обоих операндов сравнения и приведи их к одному ожидаемому типу.")
        table.insert(v56, "Для таблиц и userdata проверь, поддерживает ли тип нужную операцию сравнения.")
        return v57("Type", "CompareType", "Операция сравнения получила несовместимые значения.", "Высокая")
    end

    if string.find(v55, "attempt to get length of a nil value", 1, true) then
        table.insert(v56, "Проверь значение перед оператором #: оно равно nil в момент вычисления.")
        table.insert(v56, "Если длина необязательного значения допустима, задай явное значение по умолчанию или проверь nil до применения #.")
        return v57("Nil / Type", "NilLength", "Оператор длины применён к nil вместо строки или таблицы.", "Высокая")
    end

    if string.find(v55, "attempt to call a table value", 1, true)
        or string.find(v55, "attempt to call a string value", 1, true)
        or string.find(v55, "attempt to call a number value", 1, true)
        or string.find(v55, "attempt to call a boolean value", 1, true) then
        table.insert(v56, "Проверь, что вызываемое выражение действительно содержит функцию: выведи type(value) перед вызовом.")
        table.insert(v56, "Проверь, не затёр ли переменной имя функции или стандартной библиотеки.")
        return v57("Type / Scope", "NotCallable", "Код попытался вызвать значение, которое не является функцией.", "Высокая")
    end

    if string.find(v55, "attempt to index a boolean value", 1, true)
        or string.find(v55, "attempt to index a number value", 1, true)
        or string.find(v55, "attempt to index a string value", 1, true)
        or string.find(v55, "attempt to index a function value", 1, true)
        or string.find(v55, "attempt to index a thread value", 1, true) then
        table.insert(v56, "Проверь тип значения слева от '.' или '['. Оно должно поддерживать индексирование или доступ к членам.")
        table.insert(v56, "Проверь присваивание переменной и не перепутаны ли объект и его имя/значение.")
        return v57("Type / Index", "InvalidIndexType", "Код пытается индексировать примитивное значение неподходящего типа.", "Высокая")
    end

    if string.find(v55, "invalid argument", 1, true) or string.find(v55, "bad argument", 1, true) then
        table.insert(v56, "Сверь номер аргумента и его ожидаемый тип с сигнатурой вызванной функции.")
        table.insert(v56, "Проверь, не передаётся ли nil вместо обязательного значения.")
        return v57("Type / API", "ArgumentMismatch", "Функция получила аргумент неподходящего типа или формата.", "Высокая")
    end

    if string.find(v55, "not a valid member", 1, true) or string.find(v55, "is not a valid member", 1, true) then
        table.insert(v56, "Проверь имя свойства/дочернего объекта и класс Instance, к которому обращаешься.")
        table.insert(v56, "Если это дочерний Instance, используй FindFirstChild или WaitForChild с подходящей обработкой отсутствия объекта.")
        return v57("Roblox API", "InvalidMember", "У объекта отсутствует запрошенный член либо используется неподходящий класс.", "Высокая")
    end

    if string.find(v55, "unable to cast", 1, true) or string.find(v55, "cannot cast", 1, true) then
        table.insert(v56, "Проверь тип значения, передаваемого Roblox API, и допустимые типы этого параметра.")
        return v57("Roblox API / Type", "InvalidCast", "Roblox API не смог преобразовать значение в ожидаемый тип.", "Высокая")
    end

    if string.find(v55, "attempt to iterate", 1, true) or string.find(v55, "bad argument #1 to 'pairs'", 1, true) or string.find(v55, "bad argument #1 to 'ipairs'", 1, true) then
        table.insert(v56, "Проверь, что источник итерации — таблица или другой допустимый для этой формы цикла объект.")
        table.insert(v56, "Если источник может отсутствовать, обработай nil до pairs/ipairs/for.")
        return v57("Type / Index", "InvalidIterable", "Код попытался выполнить итерацию по значению неподходящего типа.", "Высокая")
    end

    table.insert(v56, "Сохрани полный traceback и исходный участок вокруг указанной строки.")
    table.insert(v56, "Проверь значения и типы аргументов непосредственно перед местом сбоя.")
    return v57("Unknown", "UnknownError", "Текст ошибки не соответствует известному шаблону. Диагноз не следует считать установленным.", "Низкая")
end

local function v62(v7, v47, v63)
    local v64 = {}
    if type(v7) ~= "string" or type(v47) ~= "number" then
        return v64
    end

    local v8 = v6(v7)
    local v65 = math.max(1, v47 - (v63 or 2))
    local v66 = math.min(#v8, v47 + (v63 or 2))

    for v67 = v65, v66 do
        table.insert(v64, {
            Number = v67,
            Text = v8[v67],
            IsErrorLine = v67 == v47,
        })
    end

    return v64
end

local function v68(v7, v9)
    local v69 = string.sub(v7, v9)
    local v70 = string.match(v69, "^%[(=*)%[")
    if v70 == nil then
        return nil, nil
    end
    return v70, #v70 + 2
end

local function v71(v7, v9, v70)
    local v72 = "]" .. v70 .. "]"
    local v73 = string.find(v7, v72, v9, true)
    if not v73 then
        return #v7 + 1
    end
    return v73 + #v72
end

local function v74(v7)
    local v75 = {}
    local v67 = 1
    local v12 = 1
    local v76 = 1
    local v77 = #v7

    local function v78()
        local v79 = string.sub(v7, v67, v67)
        v67 = v67 + 1
        if v79 == "\n" then
            v12 = v12 + 1
            v76 = 1
        else
            v76 = v76 + 1
        end
        return v79
    end

    local function v80(v81)
        while v67 <= v81 and v67 <= v77 do
            v78()
        end
    end

    local function v82(v83)
        v78()
        while v67 <= v77 do
            local v84 = v78()
            if v84 == "\\" and v67 <= v77 then
                v78()
            elseif v84 == v83 then
                return
            end
        end
    end

    while v67 <= v77 do
        local v79 = string.sub(v7, v67, v67)
        local v85 = string.sub(v7, v67 + 1, v67 + 1)

        if v79 == " " or v79 == "\t" or v79 == "\r" or v79 == "\n" then
            v78()
        elseif v79 == "-" and v85 == "-" then
            local v70, v86 = v68(v7, v67 + 2)
            if v70 ~= nil then
                local v87 = v71(v7, v67 + 2 + v86, v70)
                v80(v87 - 1)
            else
                while v67 <= v77 and string.sub(v7, v67, v67) ~= "\n" do
                    v78()
                end
            end
        elseif v79 == "'" or v79 == '"' or v79 == "`" then
            -- Backtick interpolation is treated as a string for this delimiter scan.
            -- The real loadstring compiler remains authoritative for Luau syntax.
            v82(v79)
        elseif v79 == "[" then
            local v70, v86 = v68(v7, v67)
            if v70 ~= nil then
                local v87 = v71(v7, v67 + v86, v70)
                v80(v87 - 1)
            else
                table.insert(v75, { Value = v79, Line = v12, Column = v76 })
                v78()
            end
        elseif v2[v79] or v3[v79] then
            table.insert(v75, { Value = v79, Line = v12, Column = v76 })
            v78()
        else
            v78()
        end
    end

    return v75
end

local function v88(v89, v59, v58, v49, v47, v76, v90, v61)
    table.insert(v89, {
        Code = v59,
        Kind = v58,
        Message = v49,
        Line = v47,
        Column = v76,
        Suggestion = v90,
        Confidence = v61,
    })
end

local v91 = {
    ["and"] = true, ["break"] = true, ["do"] = true, ["else"] = true, ["elseif"] = true,
    ["end"] = true, ["false"] = true, ["for"] = true, ["function"] = true, ["if"] = true,
    ["in"] = true, ["local"] = true, ["nil"] = true, ["not"] = true, ["or"] = true,
    ["repeat"] = true, ["return"] = true, ["then"] = true, ["true"] = true,
    ["until"] = true, ["while"] = true,
}

local v92 = {
    _G = true, _VERSION = true,
    assert = true, collectgarbage = true, coroutine = true, debug = true,
    dofile = true, error = true, getfenv = true, getmetatable = true,
    ipairs = true, load = true, loadfile = true, loadstring = true,
    math = true, next = true, pairs = true, pcall = true, print = true,
    rawequal = true, rawget = true, rawlen = true, rawset = true,
    require = true, select = true, setfenv = true, setmetatable = true,
    string = true, table = true, tonumber = true, tostring = true,
    type = true, unpack = true, xpcall = true, utf8 = true,
    warn = true, typeof = true, task = true, game = true, workspace = true,
    script = true, Enum = true, Instance = true, Vector2 = true, Vector3 = true,
    Vector2int16 = true, Vector3int16 = true, CFrame = true, Color3 = true,
    UDim = true, UDim2 = true, BrickColor = true, Ray = true,
    RaycastParams = true, OverlapParams = true, TweenInfo = true,
    NumberRange = true, NumberSequence = true, ColorSequence = true,
    PhysicalProperties = true, Region3 = true, Random = true, DateTime = true,
    tick = true, time = true, wait = true, spawn = true, delay = true,
    shared = true, plugin = true, settings = true, UserSettings = true,
    stats = true, version = true, elapsedTime = true, os = true, io = true,
    package = true,
}

local function v93(v7)
    local v75 = {}
    local v67 = 1
    local v12 = 1
    local v76 = 1
    local v77 = #v7

    local function v78()
        local v79 = string.sub(v7, v67, v67)
        v67 = v67 + 1
        if v79 == "\n" then
            v12 = v12 + 1
            v76 = 1
        else
            v76 = v76 + 1
        end
        return v79
    end

    local function v80(v81)
        while v67 <= v81 and v67 <= v77 do
            v78()
        end
    end

    local function v82(v83)
        v78()
        while v67 <= v77 do
            local v84 = v78()
            if v84 == "\\" and v67 <= v77 then
                v78()
            elseif v84 == v83 then
                return
            end
        end
    end

    local function v94(v14, v58, v95, v96)
        table.insert(v75, {
            Value = v14,
            Kind = v58,
            Line = v95,
            Column = v96,
        })
    end

    while v67 <= v77 do
        local v79 = string.sub(v7, v67, v67)
        local v85 = string.sub(v7, v67 + 1, v67 + 1)

        if v79 == " " or v79 == "\t" or v79 == "\r" or v79 == "\n" then
            v78()
        elseif v79 == "-" and v85 == "-" then
            local v70, v86 = v68(v7, v67 + 2)
            if v70 ~= nil then
                local v87 = v71(v7, v67 + 2 + v86, v70)
                v80(v87 - 1)
            else
                while v67 <= v77 and string.sub(v7, v67, v67) ~= "\n" do
                    v78()
                end
            end
        elseif v79 == "'" or v79 == '"' or v79 == "`" then
            v82(v79)
        elseif v79 == "[" then
            local v70, v86 = v68(v7, v67)
            if v70 ~= nil then
                local v87 = v71(v7, v67 + v86, v70)
                v80(v87 - 1)
            else
                local v95, v96 = v12, v76
                v94(v79, "symbol", v95, v96)
                v78()
            end
        elseif string.match(v79, "[%a_]") then
            local v95, v96 = v12, v76
            local v9 = v67
            repeat
                v78()
                v79 = string.sub(v7, v67, v67)
            until v67 > v77 or not string.match(v79, "[%w_]")
            v94(string.sub(v7, v9, v67 - 1), "identifier", v95, v96)
        else
            local v95, v96 = v12, v76
            v94(v79, "symbol", v95, v96)
            v78()
        end
    end

    return v75
end

local function v97(v7)
    local v89 = {}
    local v75 = v93(v7)
    local v98 = {}

    local function v99(v58, v100)
        table.insert(v98, {
            Kind = v58,
            Line = v100.Line,
            Column = v100.Column,
            AwaitDo = v58 == "for" or v58 == "while",
        })
    end

    for v25, v100 in ipairs(v75) do
        local v14 = v100.Value
        if v100.Kind == "identifier" then
            if v14 == "function" or v14 == "if" or v14 == "repeat" or v14 == "for" or v14 == "while" then
                v99(v14, v100)
            elseif v14 == "do" then
                local v101 = v98[#v98]
                if v101 and v101.AwaitDo then
                    v101.AwaitDo = false
                else
                    v99("do", v100)
                end
            elseif v14 == "end" then
                local v101 = v98[#v98]
                if not v101 then
                    v88(
                        v89,
                        "UNMATCHED_END",
                        "Block structure (heuristic)",
                        "Найден end без открытого блока, который он мог бы закрыть.",
                        v100.Line,
                        v100.Column,
                        "Проверь лишний end или отсутствующий открывающий if/function/do/for/while выше.",
                        "Средняя"
                    )
                elseif v101.Kind == "repeat" then
                    v88(
                        v89,
                        "END_CANNOT_CLOSE_REPEAT",
                        "Block structure (heuristic)",
                        "Блок repeat закрывается через until, а не через end.",
                        v100.Line,
                        v100.Column,
                        "Замени закрытие на until <условие> и проверь, что условие завершает цикл.",
                        "Средняя"
                    )
                    table.remove(v98)
                else
                    table.remove(v98)
                end
            elseif v14 == "until" then
                local v101 = v98[#v98]
                if v101 and v101.Kind == "repeat" then
                    table.remove(v98)
                else
                    v88(
                        v89,
                        "UNMATCHED_UNTIL",
                        "Block structure (heuristic)",
                        "until найден без соответствующего repeat.",
                        v100.Line,
                        v100.Column,
                        "Проверь, должен ли перед этим местом начинаться цикл repeat.",
                        "Средняя"
                    )
                end
            end
        end
    end

    for v67 = #v98, 1, -1 do
        local v102 = v98[v67]
        if v102.Kind == "repeat" then
            v88(
                v89,
                "MISSING_UNTIL",
                "Block structure (heuristic)",
                "Блок repeat из этой строки не закрыт через until.",
                v102.Line,
                v102.Column,
                "Добавь until <условие> после тела цикла repeat.",
                "Средняя"
            )
        else
            v88(
                v89,
                "MISSING_END",
                "Block structure (heuristic)",
                "Вероятно, не закрыт блок " .. v102.Kind .. " из этой строки.",
                v102.Line,
                v102.Column,
                "Найди конец соответствующего блока и добавь end с учётом вложенности.",
                "Средняя"
            )
        end
    end

    return v89
end

local function v103(v75)
    local v104 = {}

    local function v105(v100)
        if v100 and v100.Kind == "identifier" and not v91[v100.Value] then
            v104[v100.Value] = true
        end
    end

    for v67, v100 in ipairs(v75) do
        if v100.Kind == "identifier" and v100.Value == "local" then
            local v106 = v75[v67 + 1]
            if v106 and v106.Value == "function" then
                v105(v75[v67 + 2])
            else
                local v107 = v67 + 1
                v105(v75[v107])
                v107 = v107 + 1
                while v75[v107] and v75[v107].Value == "," do
                    v105(v75[v107 + 1])
                    v107 = v107 + 2
                end
            end
        elseif v100.Kind == "identifier" and v100.Value == "for" then
            local v107 = v67 + 1
            while v75[v107] and v75[v107].Value ~= "=" and v75[v107].Value ~= "in" and v75[v107].Value ~= "do" do
                v105(v75[v107])
                v107 = v107 + 1
            end
        elseif v100.Kind == "identifier" and v100.Value == "function" then
            local v107 = v67 + 1
            if v75[v107] and v75[v107].Kind == "identifier" then
                v105(v75[v107])
            end
            while v75[v107] and v75[v107].Value ~= "(" do
                v107 = v107 + 1
            end
            if v75[v107] and v75[v107].Value == "(" then
                v107 = v107 + 1
                local v108 = 1
                while v75[v107] and v108 > 0 do
                    if v75[v107].Value == "(" then
                        v108 = v108 + 1
                    elseif v75[v107].Value == ")" then
                        v108 = v108 - 1
                    elseif v108 == 1 and v75[v107].Kind == "identifier" then
                        v105(v75[v107])
                    end
                    v107 = v107 + 1
                end
            end
        end
    end

    return v104
end

local function v109(v7, v110)
    local v89 = {}
    local v75 = v93(v7)
    local v104 = v103(v75)
    local v111 = {}

    for v16 in pairs(v92) do
        v111[v16] = true
    end

    local v112 = v110.Globals or v110.KnownGlobals
    if type(v112) == "table" then
        for v113, v14 in pairs(v112) do
            if type(v113) == "number" and type(v14) == "string" then
                v111[v14] = true
            elseif type(v113) == "string" and v14 then
                v111[v113] = true
            end
        end
    end

    for v67, v100 in ipairs(v75) do
        if v100.Kind == "identifier" and not v91[v100.Value] then
            local v106 = v75[v67 + 1]
            local v114 = v75[v67 - 1]
            local v115 = v106 and v106.Value == "("
            local v116 = v114 and (v114.Value == "." or v114.Value == ":")

            if v115 and not v116 and not v104[v100.Value] and not v111[v100.Value] then
                v88(
                    v89,
                    "POSSIBLE_UNDEFINED_GLOBAL_CALL",
                    "Scope / undefined reference (heuristic)",
                    "Вызов функции '" .. v100.Value .. "' не связан с известной глобальной функцией или найденным объявлением в этом файле.",
                    v100.Line,
                    v100.Column,
                    "Проверь опечатку в имени, наличие require/объявления и область видимости. Если функция предоставляется executor или внешним окружением, добавь её в options.Globals.",
                    "Средняя"
                )
            end
        end
    end

    return v89
end

function v1.AnalyzeSource(v7, v110)
    assert(type(v7) == "string", "FaultLens.AnalyzeSource: source must be a string")
    assert(v110 == nil or type(v110) == "table", "FaultLens.AnalyzeSource: options must be a table or nil")
    v110 = v110 or {}

    local v89 = {}
    local v117 = {}
    local v75 = v74(v7)

    for v25, v100 in ipairs(v75) do
        local v14 = v100.Value
        if v2[v14] then
            table.insert(v117, {
                Value = v14,
                Line = v100.Line,
                Column = v100.Column,
            })
        elseif v3[v14] then
            local v101 = v117[#v117]
            if v101 == nil then
                v88(
                    v89,
                    "UNMATCHED_CLOSER",
                    "Syntax structure",
                    "Закрывающий символ '" .. v14 .. "' не имеет соответствующего открывающего символа.",
                    v100.Line,
                    v100.Column,
                    "Проверь лишний закрывающий символ или пропущенный открывающий символ выше.",
                    "Высокая"
                )
            elseif v101.Value ~= v3[v14] then
                v88(
                    v89,
                    "MISMATCHED_DELIMITER",
                    "Syntax structure",
                    "Символ '" .. v14 .. "' не соответствует последнему открывающему символу '" .. v101.Value .. "' из строки " .. tostring(v101.Line) .. ".",
                    v100.Line,
                    v100.Column,
                    "Исправь порядок закрытия скобок: последней должна закрываться последняя открытая скобка.",
                    "Высокая"
                )
                table.remove(v117)
            else
                table.remove(v117)
            end
        end
    end

    for v67 = #v117, 1, -1 do
        local v102 = v117[v67]
        v88(
            v89,
            "UNCLOSED_DELIMITER",
            "Syntax structure",
            "Открывающий символ '" .. v102.Value .. "' из строки " .. tostring(v102.Line) .. " не закрыт; ожидался '" .. v2[v102.Value] .. "'.",
            v102.Line,
            v102.Column,
            "Добавь соответствующий закрывающий символ после полного выражения. Не вставляй его автоматически в конец файла без проверки вложенности.",
            "Высокая"
        )
    end

    local v8 = v6(v7)
    local v118 = false
    local v119 = false

    for v120, v42 in ipairs(v8) do
        if string.find(v42, "FindFirstChild", 1, true) and string.match(v42, "FindFirstChild%s*%b()%s*%.") then
            v88(
                v89,
                "POSSIBLE_NIL_CHAIN",
                "Nil / lifecycle (heuristic)",
                "Результат FindFirstChild используется сразу через точку на той же строке; если объект не найден, результат будет nil.",
                v120,
                nil,
                "Сохрани результат FindFirstChild в переменную и проверь его перед чтением свойства.",
                "Средняя"
            )
        end

        if string.find(v42, ":Connect(", 1, true) or string.find(v42, ".Connect(", 1, true) then
            v118 = true
        end
        if string.find(v42, ":Disconnect(", 1, true) or string.find(v42, ".Disconnect(", 1, true) then
            v119 = true
        end
    end

    if v118 and not v119 then
        v88(
            v89,
            "POSSIBLE_CONNECTION_LIFETIME",
            "Resource management (heuristic)",
            "В исходнике найдены подключения событий, но не найден явный вызов Disconnect.",
            nil,
            nil,
            "Проверь, должны ли соединения отключаться при завершении модуля, удалении GUI или уничтожении объекта. Для постоянных соединений Disconnect может быть не нужен.",
            "Низкая"
        )
    end

    if v110.CheckBlocks == true then
        local v121 = v97(v7)
        for v25, v122 in ipairs(v121) do
            table.insert(v89, v122)
        end
    end

    if v110.StrictGlobals == true then
        local v123 = v109(v7, v110)
        for v25, v122 in ipairs(v123) do
            table.insert(v89, v122)
        end
    end

    return v89
end

function v1.Analyze(v124, v7, v125, v110)
    assert(v124 ~= nil, "FaultLens.Analyze: errorValue is required")
    assert(v7 == nil or type(v7) == "string", "FaultLens.Analyze: source must be a string or nil")
    assert(v125 == nil or type(v125) == "string", "FaultLens.Analyze: fallbackFile must be a string or nil")
    assert(v110 == nil or type(v110) == "table", "FaultLens.Analyze: options must be a table or nil")

    local v38 = tostring(v124)
    local v46, v47, v48, v126 = v37(v38)
    local v49 = v126 or v38
    local v127 = v54(v49)
    local v128 = {}

    if v7 ~= nil then
        v128 = v1.AnalyzeSource(v7, v110)
    end

    for v25, v122 in ipairs(v128) do
        if v122.Line ~= nil and v47 ~= nil and math.abs(v122.Line - v47) <= 2 then
            table.insert(v127.Suggestions, "Дополнительная подсказка из анализа исходника: " .. v122.Message .. " Рекомендация: " .. v122.Suggestion)
        end
    end

    return {
        RawError = v38,
        File = v46 and string.sub(v46, 1, 1) == "@" and string.sub(v46, 2) or (v46 or v125),
        Line = v47,
        Column = v48,
        Message = v49,
        Kind = v127.Kind,
        Code = v127.Code,
        Confidence = v127.Confidence,
        Cause = v127.Cause,
        Suggestions = v127.Suggestions,
        Context = v62(v7, v47, 2),
        SourceFindings = v128,
    }
end

function v1.Format(v129)
    assert(type(v129) == "table", "FaultLens.Format: report must be a table")

    local v130 = {}
    table.insert(v130, "========== FAULTLENS DIAGNOSTIC ==========")
    table.insert(v130, "Category: " .. tostring(v129.Kind or "Unknown"))
    table.insert(v130, "Code: " .. tostring(v129.Code or "Unknown"))
    table.insert(v130, "Error: " .. tostring(v129.Message or v129.RawError or "Unknown error"))

    local v131 = v129.File or "file unknown"
    if v129.Line then
        v131 = v131 .. ":" .. tostring(v129.Line)
        if v129.Column then
            v131 = v131 .. ":" .. tostring(v129.Column)
        end
    end
    table.insert(v130, "Location: " .. v131)
    table.insert(v130, "Confidence: " .. tostring(v129.Confidence or "Unknown"))
    table.insert(v130, "Likely cause: " .. tostring(v129.Cause or "Not classified"))

    if v129.Context and #v129.Context > 0 then
        table.insert(v130, "--- Source context ---")
        for v25, v132 in ipairs(v129.Context) do
            local v133 = v132.IsErrorLine and ">" or " "
            table.insert(v130, v133 .. string.format("%4d | %s", v132.Number, v132.Text))
        end
    end

    if v129.Suggestions and #v129.Suggestions > 0 then
        table.insert(v130, "--- Suggested checks / fixes ---")
        for v67, v90 in ipairs(v129.Suggestions) do
            table.insert(v130, tostring(v67) .. ". " .. v90)
        end
    end

    if v129.SourceFindings and #v129.SourceFindings > 0 then
        table.insert(v130, "--- Static findings (some are heuristic) ---")
        for v25, v122 in ipairs(v129.SourceFindings) do
            local v134 = v122.Line and ("line " .. tostring(v122.Line)) or "location not exact"
            if v122.Column then
                v134 = v134 .. ", column " .. tostring(v122.Column)
            end
            table.insert(v130, string.format("[%s] %s (%s; confidence: %s)", v122.Code, v122.Message, v134, v122.Confidence))
            table.insert(v130, "  Suggestion: " .. v122.Suggestion)
        end
    end

    table.insert(v130, "==========================================")
    return table.concat(v130, "\n")
end

function v1.Diagnose(v124, v7, v125)
    local v129 = v1.Analyze(v124, v7, v125)
    return v129, v1.Format(v129)
end

-- Compile-only check. The returned chunk is NOT executed.
function v1.CheckSource(v7, v28, v110)
    assert(type(v7) == "string", "FaultLens.CheckSource: source must be a string")
    assert(v110 == nil or type(v110) == "table", "FaultLens.CheckSource: options must be a table or nil")

    v110 = v110 or {}
    local v46 = v28 or "=(FaultLens source)"
    local v135 = v110.StaticAnalysis or {}
    assert(type(v135) == "table", "FaultLens.CheckSource: StaticAnalysis must be a table")
    if v110.StrictGlobals ~= nil then
        v135 = {
            StrictGlobals = v110.StrictGlobals == true,
            Globals = v110.Globals or v135.Globals,
            KnownGlobals = v110.KnownGlobals or v135.KnownGlobals,
            CheckBlocks = v135.CheckBlocks,
        }
    end

    local v89 = v1.AnalyzeSource(v7, v135)
    local v33, v34, v31 = v27(v7, v46, v110.Compiler)

    local v57 = {
        File = v46,
        Compiler = v31,
        CompilerAvailable = v31 ~= "unavailable",
        CompileSuccess = v33 ~= nil,
        Chunk = v33,
        CompileError = v34,
        Findings = v89,
        Report = nil,
        Status = "UNKNOWN",
    }

    if not v57.CompilerAvailable then
        v57.Status = "UNVERIFIED"
        v57.Message = "Compiler is unavailable; the source was not verified by the real Lua/Luau parser."
    elseif v33 == nil then
        v57.Status = "BLOCKED"
        local v136 = tostring(v34 or "")
        local v137 = {}
        if string.find(string.lower(v136), "expected 'end'", 1, true)
            or string.find(string.lower(v136), 'expected "end"', 1, true)
            or string.find(string.lower(v136), "expected end", 1, true) then
            v137 = v97(v7)
        end
        v57.Report = v1.Analyze(v34, v7, v46, v135)
        for v25, v122 in ipairs(v137) do
            table.insert(v57.Findings, v122)
        end
        v57.Message = "The Lua/Luau compiler rejected this source. Block-structure hints are heuristic and must be checked against the compiler message."
    elseif #v89 > 0 then
        v57.Status = "PASS_WITH_WARNINGS"
        v57.Message = "The compiler accepted the source; heuristic static findings need review."
    else
        v57.Status = "READY"
        v57.Message = "The compiler accepted the source and no configured static findings were detected."
    end

    return v57
end

function v1.FormatCheck(v57)
    assert(type(v57) == "table", "FaultLens.FormatCheck: result must be a table")

    local v130 = {}
    table.insert(v130, "========== FAULTLENS LOADSTRING CHECK ==========")
    table.insert(v130, "File: " .. tostring(v57.File or "unknown"))
    table.insert(v130, "Compiler: " .. tostring(v57.Compiler or "unavailable"))

    if v57.Status == "BLOCKED" and v57.Report then
        table.insert(v130, "Result: BLOCKED — compiler error")
        table.insert(v130, v1.Format(v57.Report))
    elseif v57.Status == "UNVERIFIED" then
        table.insert(v130, "Result: UNVERIFIED — compiler unavailable")
        table.insert(v130, tostring(v57.Message))
    else
        table.insert(v130, "Compiler: PASS — syntax accepted")
        table.insert(v130, "Result: " .. tostring(v57.Status))
        table.insert(v130, tostring(v57.Message))
    end

    if v57.Findings and #v57.Findings > 0 then
        table.insert(v130, "--- Additional static findings (heuristic, not compiler errors) ---")
        for v25, v122 in ipairs(v57.Findings) do
            local v134 = v122.Line and ("line " .. tostring(v122.Line)) or "location not exact"
            if v122.Column then
                v134 = v134 .. ", column " .. tostring(v122.Column)
            end
            table.insert(v130, string.format("[%s] %s (%s; confidence: %s)", v122.Code, v122.Message, v134, v122.Confidence))
            table.insert(v130, "  Fix idea: " .. v122.Suggestion)
        end
    end

    table.insert(v130, "Note: compile success does not prove runtime, Roblox API, logic, race-condition, or performance correctness.")
    table.insert(v130, "================================================")
    return table.concat(v130, "\n")
end

-- loadstring-compatible wrapper. Returns chunk, nil, result on success;
-- nil, formatted diagnostic, result on compile failure.
function v1.LoadString(v7, v28, v110)
    local v57 = v1.CheckSource(v7, v28, v110)
    if not v57.CompileSuccess then
        return nil, v1.FormatCheck(v57), v57
    end
    return v57.Chunk, nil, v57
end

-- Creates a drop-in loadstring-style wrapper around a compiler. It compiles
-- through that compiler exactly once, prints a detailed report on failure,
-- and returns the compiled chunk without executing it.
function v1.WrapLoadString(v30, v138)
    assert(type(v30) == "function", "FaultLens.WrapLoadString: compiler must be a function")

    return function(v7, v28)
        local v57 = v1.CheckSource(v7, v28, { Compiler = v30 })
        if not v57.CompileSuccess then
            local v139 = v1.FormatCheck(v57)
            if v138 ~= false then
                if type(warn) == "function" then
                    warn(v139)
                elseif type(print) == "function" then
                    print(v139)
                end
            end
            return nil, v57.CompileError or v57.Message, v57, v139
        end

        if v57.Status == "PASS_WITH_WARNINGS" and v138 ~= false and type(warn) == "function" then
            warn(v1.FormatCheck(v57))
        end

        return v57.Chunk, nil, v57
    end
end

local function v140(v124)
    local v49 = tostring(v124)
    local v141 = debug
    if type(v141) == "table" and type(v141.traceback) == "function" then
        local v21, v142 = pcall(v141.traceback, v49, 2)
        if v21 and type(v142) == "string" then
            return v142
        end
    end
    return v49
end

-- Protects a runtime callback. It cannot resume inside a failed callback; it
-- returns false plus a report so the caller can continue with its next task.
function v1.Protect(v143, v144, v7)
    assert(type(v144) == "function", "FaultLens.Protect: callback must be a function")
    assert(v7 == nil or type(v7) == "string", "FaultLens.Protect: source must be a string or nil")

    local v21, v145 = xpcall(function()
        return v4(v144())
    end, v140)

    if not v21 then
        local v129 = v1.Analyze(v145, v7, v143)
        return false, v129, v1.Format(v129)
    end

    local v146 = v145
    return true, v5(v146, 1, v146.n)
end

-- Explicit execution helper. Call only after deciding that the source is trusted.
-- First compiles, then runs the chunk under xpcall. The default CheckSource never runs it.
function v1.Execute(v7, v28, v110)
    local v57 = v1.CheckSource(v7, v28, v110)
    if not v57.CompileSuccess then
        return false, v57, v1.FormatCheck(v57)
    end

    local v21, v145 = xpcall(function()
        return v4(v57.Chunk())
    end, v140)

    if not v21 then
        local v129 = v1.Analyze(v145, v7, v28, v110 and v110.StaticAnalysis)
        return false, v129, v1.Format(v129)
    end

    return true, v5(v145, 1, v145.n)
end

-- Optional runtime contract checker for APIs/functions whose signatures are known.
-- args should be a packed array ({ n = select("#", ...), ... }) to preserve nil slots.
-- signature = { Min = number, Max = number, Types = { "string", "number" } }.
function v1.CheckArguments(v147, v148, v149)
    assert(type(v147) == "string" and v147 ~= "", "FaultLens.CheckArguments: functionName must be a non-empty string")
    assert(type(v148) == "table", "FaultLens.CheckArguments: args must be a table")
    assert(type(v149) == "table", "FaultLens.CheckArguments: signature must be a table")
    assert(v149.Types == nil or type(v149.Types) == "table", "FaultLens.CheckArguments: signature.Types must be a table or nil")

    local v150 = tonumber(v148.n) or #v148
    local v151 = v149.Types or {}
    local v152 = tonumber(v149.Min)
    local v153 = tonumber(v149.Max)
    if v152 == nil then
        v152 = #v151
    end
    if v153 == nil then
        v153 = #v151
    end
    v152 = math.max(0, math.floor(v152))
    v153 = math.max(v152, math.floor(v153))

    local v154 = {}
    if v150 < v152 then
        table.insert(v154, string.format("%s expects at least %d argument(s), got %d.", v147, v152, v150))
    end
    if v150 > v153 then
        table.insert(v154, string.format("%s expects at most %d argument(s), got %d.", v147, v153, v150))
    end

    for v67, v155 in ipairs(v151) do
        if v67 <= v150 and v155 ~= nil then
            local v14 = v148[v67]
            local v156 = type(v14)
            if type(typeof) == "function" then
                local v21, v157 = pcall(typeof, v14)
                if v21 and type(v157) == "string" then
                    v156 = v157
                end
            end

            local v158 = false
            local v159
            if type(v155) == "string" then
                v159 = v155
                v158 = v155 == "any" or v155 == v156
            elseif type(v155) == "table" then
                v159 = table.concat(v155, " | ")
                for v25, v160 in ipairs(v155) do
                    if v160 == "any" or v160 == v156 then
                        v158 = true
                        break
                    end
                end
            else
                v159 = tostring(v155)
            end

            if not v158 then
                table.insert(v154, string.format("%s argument #%d expects %s, got %s.", v147, v67, tostring(v159), v156))
            end
        elseif v67 <= v152 and v67 > v150 then
            -- The arity error above already describes this missing argument.
        end
    end

    return {
        Success = #v154 == 0,
        Function = v147,
        ArgumentCount = v150,
        Errors = v154,
    }
end

function v1.GetCoverage()
    return {
        { Category = "Syntax", Mode = "Exact compiler check + block hints", Detail = "Uses the current environment's loadstring/load parser; when the compiler expects end, a separate heuristic scans block openers." },
        { Category = "Nil references", Mode = "Runtime classification + limited heuristic", Detail = "Classifies captured nil-index/nil-call errors; spots direct FindFirstChild(...).Member chains." },
        { Category = "Type errors", Mode = "Runtime classification + optional contracts", Detail = "Classifies captured common type errors. CheckArguments validates developer-supplied argument count/type contracts." },
        { Category = "Scope / undefined references", Mode = "Opt-in heuristic", Detail = "StrictGlobals finds likely unresolved direct function calls; it is conservative and does not implement full lexical scope resolution." },
        { Category = "Roblox API", Mode = "Runtime classification", Detail = "Classifies invalid-member, cast and argument errors; does not ship a complete Roblox API schema." },
        { Category = "Index errors", Mode = "Runtime classification", Detail = "Uses the host error text and traceback; arbitrary valid nil table lookups cannot be proven statically." },
        { Category = "Logic errors", Mode = "Not generally decidable", Detail = "Requires specifications or tests; the compiler cannot determine intended behavior." },
        { Category = "Async / race conditions", Mode = "Runtime boundary only", Detail = "Protect() catches callback failures; it does not prove the absence of races." },
        { Category = "Lifecycle", Mode = "Runtime classification + heuristic", Detail = "Classifies nil failures and direct FindFirstChild chains." },
        { Category = "Resource management", Mode = "Weak heuristic", Detail = "Flags Connect usage without any visible Disconnect call; review manually." },
        { Category = "Performance", Mode = "Not fully analyzed", Detail = "Requires profiling or dedicated loop/allocation analysis." },
        { Category = "Dependencies", Mode = "Not fully analyzed", Detail = "Requires project/module resolution metadata." },
    }
end

return v1
