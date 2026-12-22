local points = require 'config'.spawns
local destinations = require 'language'.destinations
local fallback = require '@qbx_core.config.shared'.defaultSpawn

-- Resolve the final coordinates on the server, including on confirmation. A key
-- identifies a particular property even if the list changes while the map is open.
local function coords(pos)
    if type(pos) == 'string' then
        local ok, decoded = pcall(json.decode, pos)
        if not ok then return end
        pos = decoded
    end
    if type(pos) ~= 'table' and type(pos) ~= 'vector4' and type(pos) ~= 'vector3' then return end
    local function finite(x)
        return type(x) == 'number' and x > -math.huge and x < math.huge
    end
    if not finite(pos.x) or not finite(pos.y) or not finite(pos.z) then return end
    return {x = pos.x, y = pos.y, z = pos.z, w = finite(pos.w) and pos.w or 0.0}
end

local function options(src, id, selected)
    if type(src) ~= 'number' or type(id) ~= 'string' or #id == 0 or #id > 50 then
        return {ok = false, error = 'invalid'}
    end
    local primary = GetPlayerIdentifierByType(src, 'license2')
    local secondary = GetPlayerIdentifierByType(src, 'license')
    if not primary and not secondary then return {ok = false, error = 'license'} end
    local row = MySQL.single.await([[
        SELECT p.citizenid, p.position, JSON_VALUE(p.metadata, '$.currentPropertyId') AS lastProperty,
            NOT EXISTS (SELECT 1 FROM playerskins s WHERE s.citizenid = p.citizenid AND s.active = 1) AS noSkin
        FROM players p WHERE p.citizenid = ? AND p.license IN (?, ?)
    ]], {id, primary or secondary, secondary or primary})
    if not row or row.citizenid ~= id then return {ok = false, error = 'missing'} end

    local lastProperty = tonumber(row.lastProperty)
    local houses = MySQL.query.await([[
        SELECT id, owner, property_name, coords FROM properties
        WHERE owner = ? OR (id = ? AND JSON_CONTAINS(keyholders, JSON_QUOTE(?)))
        ORDER BY id
    ]], {id, lastProperty or -1, id})
    local choices, owned, lastHouse = {}, {}, nil
    for i = 1, #houses do
        local house = houses[i]
        local pos = coords(house.coords)
        if pos then
            if house.id == lastProperty then lastHouse = pos end
            if house.owner == id then
                owned[#owned + 1] = {
                    key = 'property:' .. house.id, label = house.property_name,
                    coords = pos, propertyId = house.id,
                }
            end
        end
    end

    local last = coords(row.position)
    if lastProperty then
        -- Never use an interior coordinate when the character no longer has access.
        last = lastHouse
    end
    if last then
        choices[1] = { key = 'last', label = destinations.last, coords = last, propertyId = lastProperty }
    end
    for i = 1, #points do
        local pos = coords(points[i].coords)
        if pos then
            choices[#choices+1] = {key = 'point:' .. i, label = points[i].label, coords = pos}
        end
    end
    for i = 1, #owned do choices[#choices+1] = owned[i] end
    if #choices == 0 then
        choices[1] = { key = 'default', label = destinations.start, coords = coords(fallback) }
    end

    if selected == nil then
        local markers = {}
        for i = 1, #choices do
            local entry = choices[i]
            markers[i] = {
                key = entry.key, label = entry.label, x = entry.coords.x, y = entry.coords.y,
                property = entry.propertyId ~= nil
            }
        end
        return {ok = true, markers = markers}
    end

    for i = 1, #choices do
        if choices[i].key == selected then
            return {ok = true, destination = choices[i], resumeEditor = row.noSkin == 1 and #owned > 0}
        end
    end
    return {ok = false, error = 'destination'}
end

-- Called only by server resources. Never accept player-supplied coordinates.
exports('GetLocations', function(src, citizenId)
    return options(src, citizenId)
end)

exports('ResolveDestination', function(src, citizenId, key)
    if type(key) ~= 'string' or #key < 1 or #key > 40 then
        return {ok = false, error = 'destination'}
    end
    return options(src, citizenId, key)
end)
