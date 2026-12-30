local MAX_LABELS = 99

local entries = {}
local entriesByResource = {}
local labels = {}
local labelCount = 0
local nextId = 0

---@param label string
---@return boolean? success, string? err
local function registerLabel(label)
    if labels[label] then
        return true
    end

    if labelCount >= MAX_LABELS then
        return nil, ('blip labels are limited to %d slots; rejected because it would break the map'):format(MAX_LABELS)
    end

    labels[label] = true
    labelCount += 1

    return true
end

---@param id any
---@param resource string
---@return table? entry, string? err
local function getEntry(id, resource)
    if type(id) ~= 'number' then
        return nil, ('blip id must be a number (received %s)'):format(type(id))
    end

    local owned = entriesByResource[resource]
    local entry = owned and owned[id]
    if entry then
        return entry
    end

    local existing = entries[id]
    if not existing then
        return nil, ('blip #%d does not exist'):format(id)
    end

    return nil, ('resource "%s" cannot access blip #%d owned by "%s"'):format(resource, id, existing.resource)
end

---@param id number
---@param entry table
local function deleteEntry(id, entry)
    RemoveBlip(entry.handle)

    entries[id] = nil

    local owned = entriesByResource[entry.resource]
    if not owned then
        return
    end

    owned[id] = nil
    if next(owned) == nil then
        entriesByResource[entry.resource] = nil
    end
end

---@param data table
---@param resource string
---@return number? id, string? err
local function addEntry(data, resource)
    if type(data) ~= 'table' then
        return nil, ('blip data must be a table (received %s)'):format(type(data))
    end

    if type(data.coords) ~= 'vector3' then
        return nil, 'blip coords must be a vector3'
    end

    if data.label ~= nil then
        if type(data.label) ~= 'string' then
            return nil, ('blip label must be a string (received %s)'):format(type(data.label))
        end

        local success, err = registerLabel(data.label)
        if not success then
            return nil, err
        end
    end

    nextId += 1
    local id = nextId
    local handle = AddBlipForCoord(data.coords.x, data.coords.y, data.coords.z)

    if data.sprite then SetBlipSprite(handle, data.sprite) end
    if data.color then SetBlipColour(handle, data.color) end
    if data.scale then SetBlipScale(handle, data.scale) end

    SetBlipAlpha(handle, data.alpha or 255)
    SetBlipDisplay(handle, data.display or 2)
    SetBlipAsShortRange(handle, data.range ~= false)

    if data.label then
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(data.label)
        EndTextCommandSetBlipName(handle)
    end

    local entry = { handle = handle, resource = resource }

    entries[id] = entry

    local owned = entriesByResource[resource]
    if not owned then
        owned = {}
        entriesByResource[resource] = owned
    end

    owned[id] = entry

    return id
end

---@return string? resource, string? err
local function getInvoker()
    local resource = GetInvokingResource()
    if not resource or resource == GetCurrentResourceName() then
        return nil, 'blips must be managed by an external resource'
    end

    return resource
end

---@param data table
---@return number? id, string? err
local function addBlip(data)
    local resource, err = getInvoker()
    if not resource then
        return nil, err
    end

    return addEntry(data, resource)
end

---@param id number
---@param label string
---@return boolean? success, string? err
local function setBlipLabel(id, label)
    local resource, resourceErr = getInvoker()
    if not resource then
        return nil, resourceErr
    end

    local entry, err = getEntry(id, resource)
    if not entry then
        return nil, err
    end

    if type(label) ~= 'string' then
        return nil, ('blip label must be a string (received %s)'):format(type(label))
    end

    local success, labelErr = registerLabel(label)
    if not success then
        return nil, labelErr
    end

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label)
    EndTextCommandSetBlipName(entry.handle)

    return true
end

---@param id number
---@param coords vector3
---@return boolean? success, string? err
local function moveBlip(id, coords)
    local resource, resourceErr = getInvoker()
    if not resource then
        return nil, resourceErr
    end

    local entry, err = getEntry(id, resource)
    if not entry then
        return nil, err
    end

    if type(coords) ~= 'vector3' then
        return nil, 'blip coords must be a vector3'
    end

    SetBlipCoords(entry.handle, coords.x, coords.y, coords.z)

    return true
end

---@param id number
---@return boolean? success, string? err
local function removeBlip(id)
    local resource, resourceErr = getInvoker()
    if not resource then
        return nil, resourceErr
    end

    local entry, err = getEntry(id, resource)
    if not entry then
        return nil, err
    end

    deleteEntry(id, entry)

    return true
end

AddEventHandler('onResourceStop', function(resource)
    local owned = entriesByResource[resource]
    if not owned then
        return
    end

    for id, entry in pairs(owned) do
        RemoveBlip(entry.handle)
        entries[id] = nil
    end

    entriesByResource[resource] = nil
end)

exports('AddBlip', addBlip)
exports('SetBlipLabel', setBlipLabel)
exports('MoveBlip', moveBlip)
exports('RemoveBlip', removeBlip)
