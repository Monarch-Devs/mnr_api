---@param params MnrCommandParam[]
---@param args string[]
---@return table? checked, string? invalidParam
local function checkArgs(params, args)
    local checked = {}

    for i = 1, #params do
        local param = params[i]
        local value = args[i]

        if value ~= nil and param.kind == 'number' then
            value = tonumber(value)
            if not value then
                return nil, param.name
            end
        end

        if value == nil and not param.optional then
            return nil, param.name
        end

        checked[param.name] = value
    end

    return checked
end

local function command(name, options, handler)
    local params = options and options.params or {}
    local restricted = options and options.restricted

    RegisterCommand(name, function(source, args, raw)
        local checked, invalid = checkArgs(params, args)
        if not checked then
            print(('^3command "%s": missing or invalid argument "%s"^0'):format(name, invalid))
            return
        end

        handler(source, checked, raw)
    end, restricted and true or false)
end

return command