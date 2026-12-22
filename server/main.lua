local points = require 'config'.spawns
local labels = require 'language'.destinations
local fallback = require '@qbx_core.config.shared'.defaultSpawn

local function failure(reason)
    return {ok = false, error = reason}
end

local function finite(x)
    return type(x) == 'number' and x > -math.huge and x < math.huge
end

local function coords(pos)
    if type(pos) == 'string' then
        local ok, decoded = pcall(json.decode, pos)
        if not ok then return end
        pos = decoded
    end
    local kind = type(pos)
    if kind ~= 'table' and kind ~= 'vector4' and kind ~= 'vector3' then return end
    if not finite(pos.x) or not finite(pos.y) or not finite(pos.z) then return end
    return {x = pos.x, y = pos.y, z = pos.z, w = finite(pos.w) and pos.w or 0.0}
end

-- Only configuration is static. Ownership, last position and access are read
-- again on confirmation, even if the selector was opened just before it.
local fixed, byKey = {}, {}
for i, point in ipairs(points) do
    local pos = coords(point.coords)
    if pos and type(point.label) == 'string' then
        local entry = {key = 'point:' .. i, label = point.label, coords = pos}
        fixed[#fixed + 1] = entry
        byKey[entry.key] = entry
    end
end

local listQuery = [[
    SELECT p.citizenid, p.position, JSON_VALUE(p.metadata, '$.currentPropertyId') AS lastProperty
    FROM players p WHERE p.citizenid = ? AND p.license IN (?, ?)
]]
local confirmQuery = [[
    SELECT p.citizenid, p.position, JSON_VALUE(p.metadata, '$.currentPropertyId') AS lastProperty,
        NOT EXISTS (SELECT 1 FROM playerskins s WHERE s.citizenid = p.citizenid AND s.active = 1) AS noSkin
    FROM players p WHERE p.citizenid = ? AND p.license IN (?, ?)
]]

-- A property confirmation with a saved appearance only needs the selected
-- row. A keyholder may return to their last interior but cannot list it as owned.
local function properties(id, lastProperty, selected, propertyId, noSkin)
    if selected and selected ~= 'default' and not noSkin then
        if selected == 'last' then propertyId = lastProperty end
        if not propertyId then return {} end
        return MySQL.query.await([[
            SELECT id, owner, property_name, coords FROM properties
            WHERE id = ? AND (owner = ? OR (id = ? AND JSON_CONTAINS(keyholders, JSON_QUOTE(?))))
        ]], {propertyId, id, lastProperty or -1, id})
    end
    return MySQL.query.await([[
        SELECT id, owner, property_name, coords FROM properties
        WHERE owner = ? OR (id = ? AND JSON_CONTAINS(keyholders, JSON_QUOTE(?)))
        ORDER BY id
    ]], {id, lastProperty or -1, id})
end

local function marker(entry)
    return {
        key = entry.key, label = entry.label, x = entry.coords.x, y = entry.coords.y,
        property = entry.propertyId ~= nil
    }
end

local function options(src, id, selected, selectedProperty)
    if type(src) ~= 'number' or type(id) ~= 'string' or #id == 0 or #id > 50 or not utf8.len(id) then
        return failure('invalid')
    end
    local primary = GetPlayerIdentifierByType(src, 'license2')
    local secondary = GetPlayerIdentifierByType(src, 'license')
    if not primary and not secondary then return failure('license') end
    local row = MySQL.single.await(selected and confirmQuery or listQuery, {id, primary or secondary, secondary or primary})
    if not row or row.citizenid ~= id then return failure('missing') end

    local lastProperty = tonumber(row.lastProperty)
    local noSkin = row.noSkin == true or tonumber(row.noSkin) == 1
    local destination = byKey[selected]
    local listing = selected == nil or selected == 'default'
    local last, owned, resumeEditor = nil, {}, false
    if not lastProperty and (listing or selected == 'last') then
        last = coords(row.position)
    end

    local houses = properties(id, lastProperty, selected, selectedProperty, noSkin)
    for _, house in ipairs(houses) do
        local propertyId = tonumber(house.id)
        local key = 'property:' .. house.id
        local isLast = propertyId == lastProperty and (listing or selected == 'last')
        local isOwner = house.owner == id
        local wanted = isOwner and (listing or key == selected)
        local needsEditorCheck = isOwner and noSkin and not resumeEditor
        local pos = propertyId and (isLast or wanted or needsEditorCheck) and coords(house.coords)
        if pos then
            if isLast then last = pos end
            if needsEditorCheck then resumeEditor = true end
            if wanted then
                local entry = {key = key, label = house.property_name, coords = pos, propertyId = propertyId}
                if listing then owned[#owned + 1] = entry else destination = entry end
            end
        end
    end

    if last then
        last = {key = 'last', label = labels.last, coords = last, propertyId = lastProperty}
    end
    if selected == 'last' then destination = last end
    if listing and not last and #fixed == 0 and #owned == 0 then
        local pos = coords(fallback)
        if not pos then return failure('destination') end
        destination = {key = 'default', label = labels.start, coords = pos}
    end
    if selected then
        if not destination then return failure('destination') end
        return {ok = true, destination = destination, resumeEditor = resumeEditor}
    end

    local markers = {}
    if last then markers[1] = marker(last) end
    for _, entry in ipairs(fixed) do markers[#markers + 1] = marker(entry) end
    for _, entry in ipairs(owned) do markers[#markers + 1] = marker(entry) end
    if destination then markers[1] = marker(destination) end
    return {ok = true, markers = markers}
end

exports('GetLocations', function(src, citizenId)
    return options(src, citizenId)
end)

exports('ResolveDestination', function(src, citizenId, key)
    if type(key) ~= 'string' or #key > 40 then return failure('destination') end
    local propertyId
    if key ~= 'last' and not byKey[key] and not (key == 'default' and #fixed == 0) then
        propertyId = tonumber(key:match('^property:([1-9]%d*)$'))
        if not propertyId or propertyId > 2147483647 then return failure('destination') end
    end
    return options(src, citizenId, key, propertyId)
end)
