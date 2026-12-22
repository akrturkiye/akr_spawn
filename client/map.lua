-- Map handles and highlights belong to a single selection.
local map, markers, current
local width, height, resizeIn
local removeMethods = {'REMOVE_HIGHLIGHT', 'REMOVE_ARROW'}
local function highlight(index)
    if not map or not markers[index] then return false end
    if index == current then return true end
    if current then
        for _, method in ipairs(removeMethods) do
            BeginScaleformMovieMethod(map, method)
            ScaleformMovieMethodAddParamInt(current)
            EndScaleformMovieMethod()
        end
    end
    current = index
    local point = markers[index]
    BeginScaleformMovieMethod(map, 'ADD_HIGHLIGHT')
    ScaleformMovieMethodAddParamInt(index)
    ScaleformMovieMethodAddParamFloat(point.x)
    ScaleformMovieMethodAddParamFloat(point.y)
    ScaleformMovieMethodAddParamFloat(475.0)
    ScaleformMovieMethodAddParamInt(85)
    ScaleformMovieMethodAddParamInt(221)
    ScaleformMovieMethodAddParamInt(255)
    ScaleformMovieMethodAddParamInt(100)
    EndScaleformMovieMethod()

    BeginScaleformMovieMethod(map, 'ADD_ARROW')
    ScaleformMovieMethodAddParamInt(index)
    ScaleformMovieMethodAddParamFloat(point.x + (point.x < 0 and 1700.0 or -1700.0))
    ScaleformMovieMethodAddParamFloat(point.y + (point.y < 1500 and 900.0 or -900.0))
    ScaleformMovieMethodAddParamFloat(point.x)
    ScaleformMovieMethodAddParamFloat(point.y)
    ScaleformMovieMethodAddParamFloat(20.0)
    EndScaleformMovieMethod()
    return true
end

local function close()
    if not map then return end
    BeginScaleformMovieMethod(map, 'CLEANUP')
    EndScaleformMovieMethod()
    SetScaleformMovieAsNoLongerNeeded(map)
    map, markers, current = nil, nil, nil
end

local function open(points, isCurrent)
    local movie = lib.requestScaleformMovie('HEISTMAP_MP', 5000)
    if not movie or movie == 0 then return false end
    if not isCurrent() then
        SetScaleformMovieAsNoLongerNeeded(movie)
        return false
    end
    resizeIn = 0
    map, markers = movie, points
    for i = 1, #markers do
        local point = markers[i]
        BeginScaleformMovieMethod(map, 'ADD_AREA')
        ScaleformMovieMethodAddParamInt(i)
        ScaleformMovieMethodAddParamFloat(point.x)
        ScaleformMovieMethodAddParamFloat(point.y)
        ScaleformMovieMethodAddParamFloat(215.0)
        ScaleformMovieMethodAddParamInt(9)
        ScaleformMovieMethodAddParamInt(100)
        ScaleformMovieMethodAddParamInt(247)
        ScaleformMovieMethodAddParamInt(100)
        EndScaleformMovieMethod()
    end
    highlight(1)
    return true
end

local function draw()
    if not map then return end
    if resizeIn == 0 then
        local aspect = GetAspectRatio(false)
        width = math.min(0.63, 1.44 / aspect)
        height = width * aspect / 1.6
        resizeIn = 30
    end
    resizeIn = resizeIn - 1
    DrawRect(0.5, 0.5, 1.0, 1.0, 4, 12, 27, 220)
    DrawScaleformMovie(map, 0.665, 0.5, width, height, 255, 255, 255, 255, 0)
end

return {open = open, close = close, highlight = highlight, draw = draw}
