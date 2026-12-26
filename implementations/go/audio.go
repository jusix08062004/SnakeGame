package main

import rl "github.com/gen2brain/raylib-go/raylib"

type AudioManager struct {
	initialized   bool
	Muted         bool
	eatSound      rl.Sound
	gameOverSound rl.Sound
	bgMusic       rl.Music
}

func NewAudioManager() *AudioManager {
	return &AudioManager{}
}

func (a *AudioManager) ensureInitialized() {
	if a.initialized {
		return
	}
	a.initialized = true
	rl.InitAudioDevice()

	eatWave := rl.LoadWaveFromMemory(".wav", eatWAVData, int32(len(eatWAVData)))
	a.eatSound = rl.LoadSoundFromWave(eatWave)
	rl.UnloadWave(eatWave)

	goWave := rl.LoadWaveFromMemory(".wav", gameOverWAVData, int32(len(gameOverWAVData)))
	a.gameOverSound = rl.LoadSoundFromWave(goWave)
	rl.UnloadWave(goWave)

	a.bgMusic = rl.LoadMusicStreamFromMemory(".mp3", bgMP3Data, int32(len(bgMP3Data)))
}

func (a *AudioManager) Update() {
	if a.initialized && !a.Muted {
		rl.UpdateMusicStream(a.bgMusic)
	}
}

func (a *AudioManager) PlayEat() {
	a.ensureInitialized()
	if !a.Muted {
		rl.PlaySound(a.eatSound)
	}
}

func (a *AudioManager) PlayGameOver() {
	a.ensureInitialized()
	if !a.Muted {
		rl.PlaySound(a.gameOverSound)
	}
}

func (a *AudioManager) StartMusic() {
	a.ensureInitialized()
	if !a.Muted {
		rl.StopMusicStream(a.bgMusic)
		rl.PlayMusicStream(a.bgMusic)
	}
}

func (a *AudioManager) PauseMusic() {
	if a.initialized {
		rl.PauseMusicStream(a.bgMusic)
	}
}

func (a *AudioManager) ResumeMusic() {
	if a.initialized && !a.Muted {
		rl.ResumeMusicStream(a.bgMusic)
	}
}

func (a *AudioManager) StopMusic() {
	if a.initialized {
		rl.StopMusicStream(a.bgMusic)
	}
}

func (a *AudioManager) ToggleMute() {
	a.Muted = !a.Muted
	if !a.initialized {
		return
	}
	if a.Muted {
		rl.PauseMusicStream(a.bgMusic)
	} else {
		rl.ResumeMusicStream(a.bgMusic)
	}
}

func (a *AudioManager) Close() {
	if !a.initialized {
		return
	}
	rl.UnloadMusicStream(a.bgMusic)
	rl.UnloadSound(a.eatSound)
	rl.UnloadSound(a.gameOverSound)
	rl.CloseAudioDevice()
	a.initialized = false
}
