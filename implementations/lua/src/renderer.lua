local T = require("types")

local Renderer = {}
Renderer.__index = Renderer

function Renderer.new(resPath)
    local self = setmetatable({}, Renderer)

    self.spriteSheet = RL.LoadTexture(resPath .. "snake_body.png")
    RL.SetTextureFilter(self.spriteSheet, RL.TEXTURE_FILTER_BILINEAR)

    self.canvas = RL.LoadRenderTexture({ T.GAME_WIDTH, T.GAME_HEIGHT })
    self.menuBgTex = RL.LoadRenderTexture({ T.GAME_WIDTH, T.GAME_HEIGHT })
    self.boardBgTex = RL.LoadRenderTexture({ T.BOARD_SIZE, T.BOARD_SIZE })

    local stride = 144.0
    local pad = 8.0
    local tile = 128.0
    self.headSource       = { 0.0 * stride + pad, 0.0 * stride + pad, tile, tile }
    self.bodyCornerTL     = { 1.0 * stride + pad, 0.0 * stride + pad, tile, tile }
    self.bodyCornerTR     = { 2.0 * stride + pad, 0.0 * stride + pad, tile, tile }
    self.headDeadSource   = { 0.0 * stride + pad, 1.0 * stride + pad, tile, tile }
    self.bodyCornerBL     = { 1.0 * stride + pad, 1.0 * stride + pad, tile, tile }
    self.bodyCornerBR     = { 2.0 * stride + pad, 1.0 * stride + pad, tile, tile }
    self.fruitSource      = { 0.0 * stride + pad, 2.0 * stride + pad, tile, tile }
    self.bodyTail         = { 1.0 * stride + pad, 2.0 * stride + pad, tile, tile }
    self.bodyStraight     = { 2.0 * stride + pad, 2.0 * stride + pad, tile, tile }

    -- Pre-bake Menu Background
    RL.BeginTextureMode(self.menuBgTex)
    RL.ClearBackground({ 10, 18, 18, 255 })
    for y = 0, T.GAME_HEIGHT - 1, 4 do
        local g = 18 + math.floor(y * 34 / T.GAME_HEIGHT)
        RL.DrawRectangle({ 0, y, T.GAME_WIDTH, 4 }, { 10, g, 18, 255 })
    end
    RL.EndTextureMode()

    -- Pre-bake Board Checkerboard Background
    RL.BeginTextureMode(self.boardBgTex)
    RL.ClearBackground({ 38, 114, 56, 255 })
    local light = { 46, 132, 66, 255 }
    for r = 0, T.GRID_ROWS - 1 do
        for c = 0, T.GRID_COLS - 1 do
            if ((r + c) % 2) ~= 0 then
                RL.DrawRectangle({ c * T.CELL_SIZE, r * T.CELL_SIZE, T.CELL_SIZE, T.CELL_SIZE }, light)
            end
        end
    end
    RL.EndTextureMode()

    return self
end

local function drawCenteredText(text, y, fontSize, color)
    local tw = RL.MeasureText(text, fontSize)
    RL.DrawText(text, { math.floor((T.BOARD_SIZE - tw) / 2), y }, fontSize, color)
end

function Renderer:drawMenu(menuMode, highScore, muted, time)
    RL.DrawTextureRec(
        RL.GetRenderTextureTexture(self.menuBgTex),
        { 0.0, 0.0, T.GAME_WIDTH, -T.GAME_HEIGHT },
        { 0.0, 0.0 },
        RL.WHITE
    )

    local bob = math.sin(time * 2.5) * 4.0
    RL.DrawTexturePro(
        self.spriteSheet,
        self.headSource,
        { T.BOARD_SIZE * 0.5 - 36.0, 95.0 + bob, 72.0, 72.0 },
        { 0.0, 0.0 },
        0.0,
        RL.WHITE
    )

    drawCenteredText("LUA SNAKE GAME", 190, 38, RL.GREEN)

    local pulse = math.floor(190.0 + 65.0 * math.sin(time * 4.0))
    drawCenteredText("Press [ENTER] to Start", 265, 22, { 245, 245, 245, pulse })

    local modeText = (menuMode == T.MODE_WRAP) and "[TAB] Mode: WRAP (No Walls)" or "[TAB] Mode: WALLS (Classic)"
    local modeColor = (menuMode == T.MODE_WRAP) and RL.SKYBLUE or RL.ORANGE
    drawCenteredText(modeText, 320, 20, modeColor)

    drawCenteredText(string.format("HIGH SCORE: %04d", highScore), 375, 22, RL.GOLD)
    drawCenteredText("v1.2.0  |  by JusiX (@jusix08062004)", 430, 17, { 135, 195, 150, 255 })
    drawCenteredText("WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute", 540, 16, RL.LIGHTGRAY)

    local audStr = muted and "MUTED" or "ON"
    drawCenteredText(string.format("[F11] Fullscreen   |   Audio: %s   |   [ESC] Exit", audStr), 575, 15, RL.GRAY)
end

function Renderer:drawBoardAndWorld(world, state, highScore, muted)
    local shakeX, shakeY = 0.0, 0.0
    if world.shakeTimer > 0.0 then
        local mag = (world.shakeTimer / 0.28) * 6.0
        shakeX = math.sin(world.elapsedTime * 75.0) * mag
        shakeY = math.cos(world.elapsedTime * 63.0) * mag
    end

    RL.DrawTextureRec(
        RL.GetRenderTextureTexture(self.boardBgTex),
        { 0.0, 0.0, T.BOARD_SIZE, -T.BOARD_SIZE },
        { shakeX, shakeY },
        RL.WHITE
    )

    if world.mode == T.MODE_WALLS then
        RL.DrawRectangleLinesEx({ shakeX, shakeY, T.BOARD_SIZE, T.BOARD_SIZE }, 4.0, { 220, 75, 55, 220 })
    end

    local cellF = T.CELL_SIZE
    local fruitPulse = 1.0 + 0.06 * math.sin(world.elapsedTime * 5.0)
    local fruitSize = cellF * fruitPulse
    RL.DrawTexturePro(
        self.spriteSheet,
        self.fruitSource,
        { (world.fruit.x + 0.5) * cellF + shakeX, (world.fruit.y + 0.5) * cellF + shakeY, fruitSize, fruitSize },
        { fruitSize * 0.5, fruitSize * 0.5 },
        0.0,
        RL.WHITE
    )

    if world.bonusActive then
        local bPulse = 1.05 + 0.10 * math.sin(world.elapsedTime * 9.0)
        local bSize = cellF * bPulse
        local alpha = (world.bonusTimer < 2.0) and (0.45 + 0.55 * math.sin(world.bonusTimer * 14.0)) or 1.0
        local cx = (world.bonusFruit.x + 0.5) * cellF + shakeX
        local cy = (world.bonusFruit.y + 0.5) * cellF + shakeY

        RL.DrawCircle({ cx, cy }, cellF * 0.55, RL.Fade(RL.GOLD, 0.28 * alpha))
        RL.DrawTexturePro(
            self.spriteSheet,
            self.fruitSource,
            { cx, cy, bSize, bSize },
            { bSize * 0.5, bSize * 0.5 },
            0.0,
            RL.Fade(RL.GOLD, alpha)
        )

        local ratio = math.max(0.0, math.min(1.0, world.bonusTimer / T.BONUS_LIFETIME_SEC))
        RL.DrawRectangle(
            {
                world.bonusFruit.x * T.CELL_SIZE + 3 + shakeX,
                world.bonusFruit.y * T.CELL_SIZE + T.CELL_SIZE - 4 + shakeY,
                (T.CELL_SIZE - 6) * ratio,
                3,
            },
            RL.GOLD
        )
    end

    local tailLen = #world.tail
    for i = 1, tailLen do
        local seg = world.tail[i]
        local destRec = { (seg.x + 0.5) * cellF + shakeX, (seg.y + 0.5) * cellF + shakeY, cellF, cellF }
        local origin = { cellF * 0.5, cellF * 0.5 }
        local currentDir = seg.dir
        local nextDir = (i == tailLen) and currentDir or world.tail[i + 1].dir
        local currentSource = self.bodyStraight
        local rotation = 0.0

        if i == tailLen then
            currentSource = self.bodyTail
            if currentDir == T.DIR_DOWN then rotation = 180.0
            elseif currentDir == T.DIR_LEFT then rotation = 270.0
            elseif currentDir == T.DIR_RIGHT then rotation = 90.0
            end
        elseif currentDir == nextDir then
            if currentDir == T.DIR_LEFT or currentDir == T.DIR_RIGHT then rotation = 90.0 end
        else
            if (nextDir == T.DIR_UP and currentDir == T.DIR_RIGHT) or (nextDir == T.DIR_LEFT and currentDir == T.DIR_DOWN) then
                currentSource = self.bodyCornerTL
            elseif (nextDir == T.DIR_UP and currentDir == T.DIR_LEFT) or (nextDir == T.DIR_RIGHT and currentDir == T.DIR_DOWN) then
                currentSource = self.bodyCornerTR
            elseif (nextDir == T.DIR_DOWN and currentDir == T.DIR_RIGHT) or (nextDir == T.DIR_LEFT and currentDir == T.DIR_UP) then
                currentSource = self.bodyCornerBL
            elseif (nextDir == T.DIR_DOWN and currentDir == T.DIR_LEFT) or (nextDir == T.DIR_RIGHT and currentDir == T.DIR_UP) then
                currentSource = self.bodyCornerBR
            end
        end

        RL.DrawTexturePro(self.spriteSheet, currentSource, destRec, origin, rotation, RL.WHITE)
    end

    local headAngle = 0.0
    if world.head.dir == T.DIR_RIGHT then headAngle = 90.0
    elseif world.head.dir == T.DIR_DOWN then headAngle = 180.0
    elseif world.head.dir == T.DIR_LEFT then headAngle = 270.0
    end
    local destHead = { (world.head.x + 0.5) * cellF + shakeX, (world.head.y + 0.5) * cellF + shakeY, cellF, cellF }
    local headOrigin = { cellF * 0.5, cellF * 0.5 }
    local headSrc = (state == T.STATE_GAMEOVER) and self.headDeadSource or self.headSource
    RL.DrawTexturePro(self.spriteSheet, headSrc, destHead, headOrigin, headAngle + 180.0, RL.WHITE)

    for _, p in ipairs(world.particles) do
        local a = math.max(0.0, math.min(1.0, p.life / p.maxLife))
        RL.DrawCircle({ p.x + shakeX, p.y + shakeY }, p.radius * a, { p.r, p.g, p.b, math.floor(255 * a) })
    end

    for _, ft in ipairs(world.popups) do
        local a = math.max(0.0, math.min(1.0, ft.life / ft.maxLife))
        local col = ft.isBonus and { 255, 203, 0, math.floor(255 * a) } or { 245, 245, 245, math.floor(255 * a) }
        local txt = "+" .. tostring(ft.points)
        local tw = RL.MeasureText(txt, 18)
        RL.DrawText(txt, { ft.x - tw * 0.5 + shakeX, ft.y + shakeY }, 18, col)
    end

    RL.DrawRectangle({ 0, T.BOARD_SIZE, T.GAME_WIDTH, T.HUD_HEIGHT }, { 14, 18, 22, 255 })
    RL.DrawLine({ 0, T.BOARD_SIZE }, { T.GAME_WIDTH, T.BOARD_SIZE }, 1.0, { 45, 70, 55, 255 })

    RL.DrawText(string.format("SCORE: %04d", world.score), { 14, T.BOARD_SIZE + 10 }, 20, RL.RAYWHITE)
    RL.DrawText(string.format("SPD: %d%%", world:speedPercent()), { 170, T.BOARD_SIZE + 10 }, 20, RL.GREEN)
    RL.DrawText(string.format("BEST: %04d", highScore), { 290, T.BOARD_SIZE + 10 }, 20, RL.GOLD)

    local modeBadge = (world.mode == T.MODE_WRAP) and "WRAP" or "WALL"
    local badgeCol = (world.mode == T.MODE_WRAP) and RL.SKYBLUE or RL.ORANGE
    RL.DrawText(modeBadge, { 445, T.BOARD_SIZE + 11 }, 18, badgeCol)
    RL.DrawText(muted and "[MUTE]" or "[SND]", { 512, T.BOARD_SIZE + 11 }, 18, muted and RL.RED or RL.LIGHTGRAY)
end

function Renderer:drawOverlay(state, score, highScore)
    RL.DrawRectangle({ 0, 0, T.BOARD_SIZE, T.BOARD_SIZE }, RL.Fade(RL.BLACK, 0.65))
    local cy = math.floor(T.BOARD_SIZE / 2)

    if state == T.STATE_PAUSED then
        drawCenteredText("PAUSED", cy - 50, 38, RL.RAYWHITE)
        drawCenteredText("[ENTER / P / SPACE] Resume", cy + 10, 20, RL.LIGHTGRAY)
        drawCenteredText("[M] Main Menu", cy + 42, 20, RL.GRAY)
        return
    end

    local isWin = (state == T.STATE_VICTORY)
    drawCenteredText(isWin and "YOU WIN!" or "GAME OVER", cy - 65, 40, isWin and RL.GOLD or RL.RED)
    drawCenteredText(string.format("SCORE: %d   |   BEST: %d", score, highScore), cy - 10, 22, RL.RAYWHITE)
    drawCenteredText("[ENTER] Play Again", cy + 35, 20, RL.GREEN)
    drawCenteredText("[M / ESC] Main Menu", cy + 68, 20, RL.LIGHTGRAY)
end

function Renderer:draw(world, state, menuMode, highScore, muted)
    RL.BeginTextureMode(self.canvas)
    RL.ClearBackground(RL.BLACK)
    if state == T.STATE_MENU then
        self:drawMenu(menuMode, highScore, muted, world.elapsedTime)
    else
        self:drawBoardAndWorld(world, state, highScore, muted)
        if state == T.STATE_PAUSED or state == T.STATE_GAMEOVER or state == T.STATE_VICTORY then
            self:drawOverlay(state, world.score, highScore)
        end
    end
    RL.EndTextureMode()

    RL.ClearBackground(RL.BLACK)
    local scr = RL.GetScreenSize()
    local sw, sh = scr[1], scr[2]
    local scale = math.min(sw / T.GAME_WIDTH, sh / T.GAME_HEIGHT)
    local destW = T.GAME_WIDTH * scale
    local destH = T.GAME_HEIGHT * scale
    local offsetX = (sw - destW) * 0.5
    local offsetY = (sh - destH) * 0.5

    RL.DrawTexturePro(
        RL.GetRenderTextureTexture(self.canvas),
        { 0.0, 0.0, T.GAME_WIDTH, -T.GAME_HEIGHT },
        { offsetX, offsetY, destW, destH },
        { 0.0, 0.0 },
        0.0,
        RL.WHITE
    )
end

function Renderer:cleanup()
    if self.spriteSheet then RL.UnloadTexture(self.spriteSheet) end
    if self.canvas then RL.UnloadRenderTexture(self.canvas) end
    if self.menuBgTex then RL.UnloadRenderTexture(self.menuBgTex) end
    if self.boardBgTex then RL.UnloadRenderTexture(self.boardBgTex) end
end

return Renderer
