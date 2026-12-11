local resource = GetCurrentResourceName()
local native = require

local loaded = {}
local pending = {}

local function resolve(name)
    local owner, path = name:match('^@([%w_%-]+)%.(.+)$')
    if not owner then
        owner, path = resource, name
    end

    if not path:match('^[%w_%-%.]+$') or path:match('^%.') or path:match('%.$') or path:find('..', 1, true) then
        return nil
    end

    return owner, (path:gsub('%.', '/'))..'.lua'
end

return function(name)
    if type(name) ~= 'string' then
        error(('require: name must be a string, received %s'):format(type(name)), 2)
    end

    local owner, file = resolve(name)
    if not owner then
        error(('require: invalid module name "%s"'):format(name), 2)
    end

    local key = owner..'/'..file
    if loaded[key] ~= nil then
        return loaded[key]
    end

    local running = coroutine.running()
    if pending[key] then
        local reason = pending[key] == running and 'circular dependency' or 'still loading (does it yield at top level?)'
        error(('require: "%s" %s'):format(name, reason), 2)
    end

    local code = LoadResourceFile(owner, file)
    if not code then
        if native then
            local success, library = pcall(native, name)
            if success and library ~= nil then
                loaded[key] = library

                return library
            end
        end

        local hint = IsDuplicityVersion() and '' or (' - is it listed in files{} of "%s"?'):format(owner)
        error(('require: module "%s" not found (%s)%s'):format(name, key, hint), 2)
    end

    local chunk, err = load(code, ('@@%s'):format(key), 't', _ENV)
    if not chunk then
        error(('require: %s'):format(err), 2)
    end

    pending[key] = running
    local success, result = xpcall(chunk, debug.traceback, name)
    pending[key] = nil

    if not success then
        error(result or ('require: "%s" failed without an error message'):format(name), 0)
    end

    if result == nil then
        result = true
    end

    loaded[key] = result

    return result
end