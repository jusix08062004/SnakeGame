local basePath = RL.GetBasePath()
package.path = package.path .. ";" .. basePath .. "src/?.lua"

local T = require("types")
local World = require("world")
local Storage = require("storage")
local Audio = require("audio")
local Renderer = require("renderer")

local game = {
    state = T.STATE_MENU,
    selectedMode = T.MODE_WRAP,
    highScore = 0,
    audio = nil,
    renderer = nil,
    world = nil,
}

function RL.config()
    RL.SetConfigFlags(RL.BitOr(RL.FLAG_VSYNC_HINT, RL.FLAG_WINDOW_RESIZABLE))
    RL.InitWindow({ T.GAME_WIDTH, T.GAME_HEIGHT }, "Lua Snake Game")
end

function RL.init()
    RL.SetTargetFPS(60)
    RL.SetExitKey(RL.KEY_NULL)

    local iconImg = RL.LoadImage(basePath .. "resources/snake.png")
    RL.SetWindowIcon(iconImg)
    iconImg = nil

    game.audio = Audio.new(basePath .. "resources/")
    game.renderer = Renderer.new(basePath .. "resources/")
    game.world = World.new()
    game.highScore = Storage.loadHighScore(basePath, game.selectedMode)
end

local function startNewRun()
    game.highScore = Storage.loadHighScore(basePath, game.selectedMode)
    game.world:reset(game.selectedMode)
    game.audio:startMusic()
    game.state = T.STATE_PLAYING
end

function RL.update(dt)
    if RL.IsKeyPressed(RL.KEY_F11) then
        RL.ToggleBorderlessWindowed()
    end
    if RL.IsKeyPressed(RL.KEY_V) then
        game.audio:toggleMute()
    end

    if game.state == T.STATE_MENU then
        if RL.IsKeyPressed(RL.KEY_TAB) then
            game.selectedMode = (game.selectedMode == T.MODE_WRAP) and T.MODE_WALLS or T.MODE_WRAP
            game.highScore = Storage.loadHighScore(basePath, game.selectedMode)
        elseif RL.IsKeyPressed(RL.KEY_ENTER) or RL.IsKeyPressed(RL.KEY_SPACE) then
            startNewRun()
        elseif RL.IsKeyPressed(RL.KEY_ESCAPE) then
            RL.exit()
            os.exit(0)
        end
    elseif game.state == T.STATE_PLAYING then
        if RL.IsKeyPressed(RL.KEY_ESCAPE) or RL.IsKeyPressed(RL.KEY_P) then
            game.state = T.STATE_PAUSED
            game.audio:pauseMusic()
        else
            if RL.IsKeyPressed(RL.KEY_A) or RL.IsKeyPressed(RL.KEY_LEFT)  then game.world:queueDirection(T.DIR_LEFT) end
            if RL.IsKeyPressed(RL.KEY_D) or RL.IsKeyPressed(RL.KEY_RIGHT) then game.world:queueDirection(T.DIR_RIGHT) end
            if RL.IsKeyPressed(RL.KEY_W) or RL.IsKeyPressed(RL.KEY_UP)    then game.world:queueDirection(T.DIR_UP) end
            if RL.IsKeyPressed(RL.KEY_S) or RL.IsKeyPressed(RL.KEY_DOWN)  then game.world:queueDirection(T.DIR_DOWN) end
        end
    elseif game.state == T.STATE_PAUSED then
        if RL.IsKeyPressed(RL.KEY_ESCAPE) or RL.IsKeyPressed(RL.KEY_P) or
           RL.IsKeyPressed(RL.KEY_ENTER) or RL.IsKeyPressed(RL.KEY_SPACE) then
            game.state = T.STATE_PLAYING
            game.audio:resumeMusic()
        elseif RL.IsKeyPressed(RL.KEY_M) then
            game.audio:stopMusic()
            game.state = T.STATE_MENU
        end
    elseif game.state == T.STATE_GAMEOVER or game.state == T.STATE_VICTORY then
        if RL.IsKeyPressed(RL.KEY_ENTER) then
            startNewRun()
        elseif RL.IsKeyPressed(RL.KEY_M) or RL.IsKeyPressed(RL.KEY_ESCAPE) then
            game.audio:stopMusic()
            game.state = T.STATE_MENU
        end
    end

    game.audio:update()

    if game.state == T.STATE_PLAYING then
        local ev = game.world:update(dt, true)
        if ev.ateFruit or ev.ateBonus then
            game.audio:playEat()
            if game.world.score > game.highScore then
                game.highScore = game.world.score
                Storage.saveHighScore(basePath, game.selectedMode, game.highScore)
            end
        end
        if ev.crashed then
            game.audio:stopMusic()
            game.audio:playGameOver()
            if game.world.score > game.highScore then
                game.highScore = game.world.score
                Storage.saveHighScore(basePath, game.selectedMode, game.highScore)
            end
            game.state = T.STATE_GAMEOVER
        elseif ev.won then
            game.audio:stopMusic()
            if game.world.score > game.highScore then
                game.highScore = game.world.score
                Storage.saveHighScore(basePath, game.selectedMode, game.highScore)
            end
            game.state = T.STATE_VICTORY
        end
    elseif game.state == T.STATE_MENU or game.state == T.STATE_GAMEOVER or game.state == T.STATE_VICTORY then
        game.world:update(dt, false)
    end
end

function RL.draw()
    game.renderer:draw(game.world, game.state, game.selectedMode, game.highScore, game.audio.muted)
end

function RL.exit()
    if game.audio then game.audio:cleanup() end
    if game.renderer then game.renderer:cleanup() end
end
