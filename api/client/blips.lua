---@class MnrBlipsAPI
local blips = {}

---@param data MnrBlipOptions
---@return number id
function blips.add(data)
    local id, err = exports.mnr_api:AddBlip(data)
    if not id then
        error(err, 2)
    end

    return id
end

---@param id number
---@param label string
---@return boolean
function blips.label(id, label)
    local success, err = exports.mnr_api:SetBlipLabel(id, label)
    if not success then
        error(err, 2)
    end

    return success
end

---@param id number
---@param coords vector3
---@return boolean
function blips.move(id, coords)
    local success, err = exports.mnr_api:MoveBlip(id, coords)
    if not success then
        error(err, 2)
    end

    return success
end

---@param id number
---@return boolean
function blips.remove(id)
    local success, err = exports.mnr_api:RemoveBlip(id)
    if not success then
        error(err, 2)
    end

    return success
end

return blips
