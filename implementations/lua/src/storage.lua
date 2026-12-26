local T = require("types")

local Storage = {}

local function getScorePath(basePath, mode)
    local fname = (mode == T.MODE_WRAP) and "highscore.txt" or "highscore_walls.txt"
    return basePath .. fname
end

function Storage.loadHighScore(basePath, mode)
    local path = getScorePath(basePath, mode)
    local f = io.open(path, "r")
    if not f then return 0 end
    local raw = f:read("*a")
    f:close()
    local val = tonumber((raw or ""):match("%d+")) or 0
    return (val >= 0) and math.floor(val) or 0
end

function Storage.saveHighScore(basePath, mode, score)
    if score < 0 then return end
    local path = getScorePath(basePath, mode)
    local f = io.open(path, "w")
    if not f then return end
    f:write(tostring(math.floor(score)))
    f:close()
end

return Storage
