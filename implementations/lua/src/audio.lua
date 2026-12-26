local Audio = {}
Audio.__index = Audio

function Audio.new(basePath)
    return setmetatable({
        basePath = basePath,
        initialized = false,
        muted = false,
        eatSound = nil,
        gameOverSound = nil,
        bgMusic = nil,
    }, Audio)
end

function Audio:ensureInitialized()
    if self.initialized then return end
    self.initialized = true
    RL.InitAudioDevice()
    self.eatSound = RL.LoadSound(self.basePath .. "eat.wav")
    self.gameOverSound = RL.LoadSound(self.basePath .. "gameover.wav")
    self.bgMusic = RL.LoadMusicStream(self.basePath .. "background.mp3")
end

function Audio:update()
    if self.initialized and not self.muted and self.bgMusic then
        RL.UpdateMusicStream(self.bgMusic)
    end
end

function Audio:playEat()
    self:ensureInitialized()
    if not self.muted and self.eatSound then
        RL.PlaySound(self.eatSound)
    end
end

function Audio:playGameOver()
    self:ensureInitialized()
    if not self.muted and self.gameOverSound then
        RL.PlaySound(self.gameOverSound)
    end
end

function Audio:startMusic()
    self:ensureInitialized()
    if not self.muted and self.bgMusic then
        RL.StopMusicStream(self.bgMusic)
        RL.PlayMusicStream(self.bgMusic)
    end
end

function Audio:pauseMusic()
    if self.initialized and self.bgMusic then
        RL.PauseMusicStream(self.bgMusic)
    end
end

function Audio:resumeMusic()
    if self.initialized and not self.muted and self.bgMusic then
        RL.ResumeMusicStream(self.bgMusic)
    end
end

function Audio:stopMusic()
    if self.initialized and self.bgMusic then
        RL.StopMusicStream(self.bgMusic)
    end
end

function Audio:toggleMute()
    self.muted = not self.muted
    if self.initialized and self.bgMusic then
        if self.muted then
            RL.PauseMusicStream(self.bgMusic)
        else
            RL.ResumeMusicStream(self.bgMusic)
        end
    end
end

function Audio:cleanup()
    if not self.initialized then return end
    if self.bgMusic then RL.UnloadMusicStream(self.bgMusic) end
    if self.eatSound then RL.UnloadSound(self.eatSound) end
    if self.gameOverSound then RL.UnloadSound(self.gameOverSound) end
    RL.CloseAudioDevice()
    self.initialized = false
end

return Audio
