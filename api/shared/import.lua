local cached = {}
local loading = setmetatable({}, { __mode = 'k' })

---@type MnrImportAPI
local function import(path, ext, cache, env)
    if type(path) ~= 'string' then
        error(('Path must be a string, received %s'):format(type(path)), 2)
    end

    if ext ~= 'lua' and ext ~= 'json' then
        error(('Unsupported extension "%s", expected "lua" or "json"'):format(tostring(ext)), 2)
    end

    if ext == 'lua' and cache then
        error(('Cached Lua import is not supported, use require \'%s\' instead'):format((path:gsub('/', '.'))), 2)
    end

    if cache and cached[path] ~= nil then
        return cached[path]
    end

    local file = LoadResourceFile(mnrEnv.resource, ('%s.%s'):format(path, ext))
    if not file then
        error(('No file "%s.%s"'):format(path, ext), 2)
    end

    if ext == 'json' then
        local data = json.decode(file)
        if cache and data ~= nil and data ~= false then
            cached[path] = data
        end

        return data
    end

    local chunk, err = load(file, ('@@%s/%s.lua'):format(mnrEnv.resource, path), 't', env or _ENV)
    if not chunk then
        error(('Failed loading "%s": %s'):format(path, err), 2)
    end

    local running = coroutine.running()
    local stack = loading[running] or {}
    loading[running] = stack

    if stack[path] then
        error(('Circular dependency detected while loading "%s"'):format(path), 2)
    end

    stack[path] = true
    local success, result = pcall(chunk)
    stack[path] = nil

    if not success then
        error(result or ('Failed executing "%s" without an error message'):format(path), 0)
    end

    return result
end

return import