package main

import rl "github.com/gen2brain/raylib-go/raylib"

type SnakeGame struct {
	state         GameState
	selectedMode  GameMode
	highScore     int32
	exitRequested bool
	audio         *AudioManager
	renderer      *Renderer
	world         *SnakeWorld
}

func NewSnakeGame() *SnakeGame {
	rl.SetConfigFlags(rl.FlagVsyncHint | rl.FlagWindowResizable)
	rl.InitWindow(GameWidth, GameHeight, "Go Snake Game")
	rl.SetTargetFPS(60)
	rl.SetExitKey(rl.KeyNull)

	icon := rl.LoadImageFromMemory(".png", iconPNGData, int32(len(iconPNGData)))
	rl.SetWindowIcon(*icon)
	rl.UnloadImage(icon)

	g := &SnakeGame{
		state:        StateMenu,
		selectedMode: ModeWrap,
		audio:        NewAudioManager(),
		renderer:     NewRenderer(),
		world:        NewSnakeWorld(),
	}
	g.highScore = LoadHighScore(g.selectedMode)
	return g
}

func (g *SnakeGame) Close() {
	g.renderer.Close()
	g.audio.Close()
	rl.CloseWindow()
}

func (g *SnakeGame) startNewRun() {
	g.highScore = LoadHighScore(g.selectedMode)
	g.world.Reset(g.selectedMode)
	g.audio.StartMusic()
	g.state = StatePlaying
}

func (g *SnakeGame) handleEvents() {
	if rl.IsKeyPressed(rl.KeyF11) {
		rl.ToggleBorderlessWindowed()
	}
	if rl.IsKeyPressed(rl.KeyV) {
		g.audio.ToggleMute()
	}

	switch g.state {
	case StateMenu:
		if rl.IsKeyPressed(rl.KeyTab) {
			if g.selectedMode == ModeWrap {
				g.selectedMode = ModeWalls
			} else {
				g.selectedMode = ModeWrap
			}
			g.highScore = LoadHighScore(g.selectedMode)
		}
		if rl.IsKeyPressed(rl.KeyEnter) || rl.IsKeyPressed(rl.KeySpace) {
			g.startNewRun()
		}
		if rl.IsKeyPressed(rl.KeyEscape) {
			g.exitRequested = true
		}
	case StatePlaying:
		if rl.IsKeyPressed(rl.KeyEscape) || rl.IsKeyPressed(rl.KeyP) {
			g.state = StatePaused
			g.audio.PauseMusic()
			return
		}
		if rl.IsKeyPressed(rl.KeyA) || rl.IsKeyPressed(rl.KeyLeft) {
			g.world.QueueDirection(DirLeft)
		}
		if rl.IsKeyPressed(rl.KeyD) || rl.IsKeyPressed(rl.KeyRight) {
			g.world.QueueDirection(DirRight)
		}
		if rl.IsKeyPressed(rl.KeyW) || rl.IsKeyPressed(rl.KeyUp) {
			g.world.QueueDirection(DirUp)
		}
		if rl.IsKeyPressed(rl.KeyS) || rl.IsKeyPressed(rl.KeyDown) {
			g.world.QueueDirection(DirDown)
		}
	case StatePaused:
		if rl.IsKeyPressed(rl.KeyEscape) || rl.IsKeyPressed(rl.KeyP) ||
			rl.IsKeyPressed(rl.KeyEnter) || rl.IsKeyPressed(rl.KeySpace) {
			g.state = StatePlaying
			g.audio.ResumeMusic()
		} else if rl.IsKeyPressed(rl.KeyM) {
			g.audio.StopMusic()
			g.state = StateMenu
		}
	case StateGameOver, StateVictory:
		if rl.IsKeyPressed(rl.KeyEnter) {
			g.startNewRun()
		} else if rl.IsKeyPressed(rl.KeyM) || rl.IsKeyPressed(rl.KeyEscape) {
			g.audio.StopMusic()
			g.state = StateMenu
		}
	}
}

func (g *SnakeGame) update(dt float32) {
	g.audio.Update()

	if g.state != StatePlaying {
		if g.state == StateMenu || g.state == StateGameOver || g.state == StateVictory {
			g.world.Update(dt, false)
		}
		return
	}

	ev := g.world.Update(dt, true)
	if ev.AteFruit || ev.AteBonus {
		g.audio.PlayEat()
		if g.world.Score > g.highScore {
			g.highScore = g.world.Score
			SaveHighScore(g.selectedMode, g.highScore)
		}
	}
	if ev.Crashed {
		g.audio.StopMusic()
		g.audio.PlayGameOver()
		if g.world.Score > g.highScore {
			g.highScore = g.world.Score
			SaveHighScore(g.selectedMode, g.highScore)
		}
		g.state = StateGameOver
	} else if ev.Won {
		g.audio.StopMusic()
		if g.world.Score > g.highScore {
			g.highScore = g.world.Score
			SaveHighScore(g.selectedMode, g.highScore)
		}
		g.state = StateVictory
	}
}

func main() {
	game := NewSnakeGame()
	defer game.Close()

	for !game.exitRequested && !rl.WindowShouldClose() {
		game.handleEvents()
		game.update(rl.GetFrameTime())
		game.renderer.Draw(game.world, game.state, game.selectedMode, game.highScore, game.audio.Muted)
	}
}
