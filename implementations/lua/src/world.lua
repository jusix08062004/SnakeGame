local T = require("types")

local World = {}
World.__index = World

local function randInt(min, max)
    return RL.GetRandomValue(min, max)
end

local function randFloat()
    return RL.GetRandomValue(0, 1000) / 1000.0
end

local function isOpposite(a, b)
    return (a == T.DIR_LEFT and b == T.DIR_RIGHT) or
           (a == T.DIR_RIGHT and b == T.DIR_LEFT) or
           (a == T.DIR_UP and b == T.DIR_DOWN) or
           (a == T.DIR_DOWN and b == T.DIR_UP)
end

function World.new()
    local self = setmetatable({}, World)
    self:reset(T.MODE_WRAP)
    return self
end

function World:reset(mode)
    self.mode = mode
    self.head = { x = math.floor(T.GRID_COLS / 2), y = math.floor(T.GRID_ROWS / 2), dir = T.DIR_STOP }
    self.tail = {
        { x = self.head.x, y = self.head.y + 1, dir = T.DIR_UP },
        { x = self.head.x, y = self.head.y + 2, dir = T.DIR_UP },
    }
    self.dirQueue = {}
    self.score = 0
    self.applesEaten = 0
    self.stepInterval = T.BASE_STEP_SEC
    self.stepTimer = 0.0
    self.elapsedTime = 0.0
    self.shakeTimer = 0.0
    self.bonusActive = false
    self.bonusTimer = 0.0
    self.bonusFruit = { x = 0, y = 0 }
    self.particles = {}
    self.popups = {}
    self.fruit = { x = 0, y = 0 }
    self:spawnFruit()
end

function World:isCellOccupied(x, y, includeHead, ignoreLastTail)
    if includeHead and self.head.x == x and self.head.y == y then
        return true
    end
    local limit = ignoreLastTail and (#self.tail - 1) or #self.tail
    for i = 1, limit do
        if self.tail[i].x == x and self.tail[i].y == y then
            return true
        end
    end
    return false
end

function World:findFreeCell(avoidNormalFruit, avoidBonusFruit)
    local free = {}
    for y = 0, T.GRID_ROWS - 1 do
        for x = 0, T.GRID_COLS - 1 do
            if not self:isCellOccupied(x, y, true, false) then
                local ok = true
                if avoidNormalFruit and self.fruit.x == x and self.fruit.y == y then ok = false end
                if avoidBonusFruit and self.bonusActive and self.bonusFruit.x == x and self.bonusFruit.y == y then ok = false end
                if ok then
                    free[#free + 1] = { x = x, y = y }
                end
            end
        end
    end
    if #free == 0 then return nil end
    return free[randInt(1, #free)]
end

function World:spawnFruit()
    local c = self:findFreeCell(false, true)
    if c then
        self.fruit.x = c.x
        self.fruit.y = c.y
    end
end

function World:spawnBonusFruit()
    local c = self:findFreeCell(true, false)
    if c then
        self.bonusFruit.x = c.x
        self.bonusFruit.y = c.y
        self.bonusActive = true
        self.bonusTimer = T.BONUS_LIFETIME_SEC
    end
end

function World:queueDirection(nextDir)
    if nextDir == T.DIR_STOP then return end
    if #self.dirQueue >= 2 then return end

    local effective = (#self.dirQueue == 0) and self.head.dir or self.dirQueue[#self.dirQueue]
    if effective == T.DIR_STOP and nextDir == T.DIR_DOWN then return end
    if nextDir == effective or isOpposite(nextDir, effective) then return end

    self.dirQueue[#self.dirQueue + 1] = nextDir
end

function World:spawnParticles(gx, gy, r, g, b, count)
    local cx = (gx + 0.5) * T.CELL_SIZE
    local cy = (gy + 0.5) * T.CELL_SIZE
    for _ = 1, count do
        if #self.particles >= 96 then break end
        local angle = randFloat() * (2.0 * math.pi)
        local speed = 55.0 + randFloat() * 145.0
        local maxLife = 0.28 + randFloat() * 0.28
        self.particles[#self.particles + 1] = {
            x = cx, y = cy,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed,
            life = maxLife, maxLife = maxLife,
            radius = 2.0 + randFloat() * 3.5,
            r = r, g = g, b = b,
        }
    end
end

function World:spawnPopup(gx, gy, points, isBonus)
    if #self.popups >= 16 then return end
    self.popups[#self.popups + 1] = {
        x = (gx + 0.5) * T.CELL_SIZE,
        y = (gy + 0.2) * T.CELL_SIZE,
        vy = -38.0,
        life = 0.75, maxLife = 0.75,
        points = points, isBonus = isBonus,
    }
end

function World:updateVisualFX(dt)
    local pi = 1
    while pi <= #self.particles do
        local p = self.particles[pi]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.vx = p.vx * 0.94
        p.vy = p.vy * 0.94
        p.life = p.life - dt
        if p.life <= 0.0 then
            self.particles[pi] = self.particles[#self.particles]
            self.particles[#self.particles] = nil
        else
            pi = pi + 1
        end
    end

    local fi = 1
    while fi <= #self.popups do
        local ft = self.popups[fi]
        ft.y = ft.y + ft.vy * dt
        ft.life = ft.life - dt
        if ft.life <= 0.0 then
            self.popups[fi] = self.popups[#self.popups]
            self.popups[#self.popups] = nil
        else
            fi = fi + 1
        end
    end

    if self.shakeTimer > 0.0 then
        self.shakeTimer = self.shakeTimer - dt
        if self.shakeTimer < 0.0 then self.shakeTimer = 0.0 end
    end
end

function World:stepOnce()
    local events = { ateFruit = false, ateBonus = false, crashed = false, won = false }

    local stepDir = (#self.dirQueue > 0) and table.remove(self.dirQueue, 1) or self.head.dir
    if stepDir == T.DIR_STOP then
        return events
    end

    local nx = self.head.x
    local ny = self.head.y
    if stepDir == T.DIR_LEFT then nx = nx - 1
    elseif stepDir == T.DIR_RIGHT then nx = nx + 1
    elseif stepDir == T.DIR_UP then ny = ny - 1
    elseif stepDir == T.DIR_DOWN then ny = ny + 1
    end

    if self.mode == T.MODE_WALLS then
        if nx < 0 or nx >= T.GRID_COLS or ny < 0 or ny >= T.GRID_ROWS then
            events.crashed = true
            self.shakeTimer = 0.28
            self:spawnParticles(self.head.x, self.head.y, 255, 70, 60, 22)
            return events
        end
    else
        nx = (nx + T.GRID_COLS) % T.GRID_COLS
        ny = (ny + T.GRID_ROWS) % T.GRID_ROWS
    end

    local willEatFruit = (nx == self.fruit.x and ny == self.fruit.y)
    local willEatBonus = (self.bonusActive and nx == self.bonusFruit.x and ny == self.bonusFruit.y)
    local willGrow = willEatFruit or willEatBonus

    if self:isCellOccupied(nx, ny, false, not willGrow) then
        events.crashed = true
        self.shakeTimer = 0.28
        self:spawnParticles(self.head.x, self.head.y, 255, 70, 60, 22)
        return events
    end

    self.head.dir = stepDir
    local prevX, prevY, prevDir = self.head.x, self.head.y, self.head.dir
    local oldLastX = self.tail[#self.tail].x
    local oldLastY = self.tail[#self.tail].y

    self.head.x = nx
    self.head.y = ny

    for i = #self.tail, 2, -1 do
        self.tail[i].x = self.tail[i - 1].x
        self.tail[i].y = self.tail[i - 1].y
        self.tail[i].dir = self.tail[i - 1].dir
    end
    self.tail[1].x = prevX
    self.tail[1].y = prevY
    self.tail[1].dir = prevDir

    if willGrow then
        self.tail[#self.tail + 1] = {
            x = oldLastX,
            y = oldLastY,
            dir = self.tail[#self.tail].dir,
        }
    end

    if willEatFruit then
        events.ateFruit = true
        self.score = self.score + 10
        self.applesEaten = self.applesEaten + 1
        self:spawnParticles(nx, ny, 255, 75, 55, 14)
        self:spawnPopup(nx, ny, 10, false)
        self.stepInterval = math.max(T.MIN_STEP_SEC, T.BASE_STEP_SEC - self.applesEaten * T.SPEED_ACCEL_PER_APPLE)

        if 1 + #self.tail >= T.GRID_COLS * T.GRID_ROWS then
            events.won = true
            self:spawnParticles(nx, ny, 255, 220, 60, 32)
            return events
        end
        self:spawnFruit()
        if not self.bonusActive and (self.applesEaten % 5 == 0) then
            self:spawnBonusFruit()
        end
    end

    if willEatBonus then
        events.ateBonus = true
        self.score = self.score + 30
        self.bonusActive = false
        self:spawnParticles(nx, ny, 255, 215, 45, 20)
        self:spawnPopup(nx, ny, 30, true)
    end

    return events
end

function World:update(dt, isPlaying)
    self.elapsedTime = self.elapsedTime + dt
    self:updateVisualFX(dt)
    if not isPlaying then
        return { ateFruit = false, ateBonus = false, crashed = false, won = false }
    end

    if self.bonusActive then
        self.bonusTimer = self.bonusTimer - dt
        if self.bonusTimer <= 0.0 then
            self.bonusActive = false
        end
    end

    if self.head.dir == T.DIR_STOP then
        if #self.dirQueue > 0 then
            self.stepTimer = 0.0
            return self:stepOnce()
        end
        return { ateFruit = false, ateBonus = false, crashed = false, won = false }
    end

    self.stepTimer = self.stepTimer + dt
    if self.stepTimer >= self.stepInterval then
        self.stepTimer = self.stepTimer - self.stepInterval
        return self:stepOnce()
    end

    return { ateFruit = false, ateBonus = false, crashed = false, won = false }
end

function World:speedPercent()
    if self.head.dir == T.DIR_STOP then return 0 end
    local num = T.BASE_STEP_SEC - self.stepInterval
    local den = T.BASE_STEP_SEC - T.MIN_STEP_SEC
    local pct = math.floor(100.0 * (0.25 + 0.75 * (num / den)))
    if pct > 100 then pct = 100 end
    if pct < 0 then pct = 0 end
    return pct
end

return World
