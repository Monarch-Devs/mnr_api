local jobs = {}
local listenerRegistered = false

---@param resource string
local function ensureListener(resource)
    if listenerRegistered then return end
    listenerRegistered = true

    AddEventHandler(('mnr:cronjob:%s'):format(resource), function(id, firedAt)
        if GetInvokingResource() ~= 'mnr_api' then return end
        if not jobs[id] then return end

        local d = os.date('*t', firedAt)
        Citizen.CreateThreadNow(function()
            local success, err = xpcall(jobs[id], debug.traceback, d)
            if not success then
                mnr.debug('error', 'Job %s error: %s', id, err)
            end
        end)
    end)

    AddEventHandler(('mnr:cronjob:%s:missed'):format(resource), function(id, delta)
        if GetInvokingResource() ~= 'mnr_api' then return end
        if not jobs[id] then return end

        mnr.debug('debug', 'Job %s missed by %ss, skipping', id, delta)
    end)

    AddEventHandler(('mnr:cronjob:%s:expired'):format(resource), function(id)
        if GetInvokingResource() ~= 'mnr_api' then return end

        jobs[id] = nil
    end)
end

---@class MnrCronjob
local MnrCronjob = {}
MnrCronjob.__index = MnrCronjob

function MnrCronjob:stop()
    if not jobs[self.id] then
        return false
    end

    local ok = exports.mnr_api:UnregisterCronjob(self.id)
    if ok then
        jobs[self.id] = nil
    end

    return ok == true
end

local function cronjob(expression, callback, options)
    if type(expression) ~= 'string' then error(('expression must be string, got %s'):format(type(expression)), 2) end
    if type(callback) ~= 'function' then error(('callback must be function, got %s'):format(type(callback)), 2) end

    local maxDelay = options and options.maxDelay
    if type(maxDelay) ~= 'number' or maxDelay < 0 then
        error('options.maxDelay is required and must be a non-negative number (0 to disable delay check)', 2)
    end

    ensureListener(mnrEnv.resource)

    local id, err = exports.mnr_api:RegisterCronjob(expression, maxDelay)
    if not id then
        error(('failed to register cronjob "%s": %s'):format(expression, err or 'unknown error'), 2)
    end

    local handle = setmetatable({ id = id, expression = expression }, MnrCronjob)

    jobs[id] = callback

    return handle
end

return cronjob