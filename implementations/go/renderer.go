package main

import (
	"fmt"
	"math"

	rl "github.com/gen2brain/raylib-go/raylib"
)

type Renderer struct {
	canvas             rl.RenderTexture2D
	menuBgTex          rl.RenderTexture2D
	boardBgTex         rl.RenderTexture2D
	spriteSheet        rl.Texture2D
	headSource         rl.Rectangle
	headDeadSource     rl.Rectangle
	bodyStraightSource rl.Rectangle
	bodyTailSource     rl.Rectangle
	fruitSource        rl.Rectangle
	bodyCornerTL       rl.Rectangle
	bodyCornerTR       rl.Rectangle
	bodyCornerBL       rl.Rectangle
	bodyCornerBR       rl.Rectangle
}

func NewRenderer() *Renderer {
	r := &Renderer{}
	img := rl.LoadImageFromMemory(".png", spriteSheetPNGData, int32(len(spriteSheetPNGData)))
	r.spriteSheet = rl.LoadTextureFromImage(img)
	rl.SetTextureFilter(r.spriteSheet, rl.FilterBilinear)
	rl.UnloadImage(img)

	r.canvas = rl.LoadRenderTexture(GameWidth, GameHeight)
	rl.SetTextureFilter(r.canvas.Texture, rl.FilterBilinear)

	r.menuBgTex = rl.LoadRenderTexture(GameWidth, GameHeight)
	rl.BeginTextureMode(r.menuBgTex)
	for y := int32(0); y < GameHeight; y += 4 {
		g := uint8(18 + (y*34)/GameHeight)
		rl.DrawRectangle(0, y, GameWidth, 4, rl.Color{R: 10, G: g, B: 18, A: 255})
	}
	rl.EndTextureMode()

	r.boardBgTex = rl.LoadRenderTexture(BoardSize, BoardSize)
	rl.BeginTextureMode(r.boardBgTex)
	rl.ClearBackground(rl.Color{R: 38, G: 114, B: 56, A: 255})
	light := rl.Color{R: 46, G: 132, B: 66, A: 255}
	for row := int32(0); row < GridRows; row++ {
		for col := int32(0); col < GridCols; col++ {
			if (row+col)%2 != 0 {
				rl.DrawRectangle(col*CellSize, row*CellSize, CellSize, CellSize, light)
			}
		}
	}
	rl.EndTextureMode()

	stride := float32(r.spriteSheet.Width) / 3.0
	pad := stride * (8.0 / 144.0)
	tile := stride - 2.0*pad
	r.headSource = rl.Rectangle{X: 0*stride + pad, Y: 0*stride + pad, Width: tile, Height: tile}
	r.bodyCornerTL = rl.Rectangle{X: 1*stride + pad, Y: 0*stride + pad, Width: tile, Height: tile}
	r.bodyCornerTR = rl.Rectangle{X: 2*stride + pad, Y: 0*stride + pad, Width: tile, Height: tile}
	r.headDeadSource = rl.Rectangle{X: 0*stride + pad, Y: 1*stride + pad, Width: tile, Height: tile}
	r.bodyCornerBL = rl.Rectangle{X: 1*stride + pad, Y: 1*stride + pad, Width: tile, Height: tile}
	r.bodyCornerBR = rl.Rectangle{X: 2*stride + pad, Y: 1*stride + pad, Width: tile, Height: tile}
	r.fruitSource = rl.Rectangle{X: 0*stride + pad, Y: 2*stride + pad, Width: tile, Height: tile}
	r.bodyTailSource = rl.Rectangle{X: 1*stride + pad, Y: 2*stride + pad, Width: tile, Height: tile}
	r.bodyStraightSource = rl.Rectangle{X: 2*stride + pad, Y: 2*stride + pad, Width: tile, Height: tile}

	return r
}

func (r *Renderer) Close() {
	rl.UnloadRenderTexture(r.menuBgTex)
	rl.UnloadRenderTexture(r.boardBgTex)
	rl.UnloadRenderTexture(r.canvas)
	rl.UnloadTexture(r.spriteSheet)
}

func drawCenteredText(text string, y, fontSize int32, col rl.Color) {
	tw := rl.MeasureText(text, fontSize)
	rl.DrawText(text, (BoardSize-tw)/2, y, fontSize, col)
}

func (r *Renderer) drawMenu(menuMode GameMode, highScore int32, muted bool, time float32) {
	rl.DrawTextureRec(
		r.menuBgTex.Texture,
		rl.Rectangle{X: 0, Y: 0, Width: float32(GameWidth), Height: -float32(GameHeight)},
		rl.Vector2{X: 0, Y: 0},
		rl.White,
	)

	bob := float32(math.Sin(float64(time)*2.5)) * 4.0
	rl.DrawTexturePro(
		r.spriteSheet,
		r.headSource,
		rl.Rectangle{X: float32(BoardSize)*0.5 - 36, Y: 95 + bob, Width: 72, Height: 72},
		rl.Vector2{},
		0,
		rl.White,
	)

	drawCenteredText("GO SNAKE GAME", 190, 38, rl.Green)

	pulse := uint8(190.0 + 65.0*math.Sin(float64(time)*4.0))
	drawCenteredText("Press [ENTER] to Start", 265, 22, rl.Color{R: 245, G: 245, B: 245, A: pulse})

	modeText := "[TAB] Mode: WRAP (No Walls)"
	modeColor := rl.SkyBlue
	if menuMode == ModeWalls {
		modeText = "[TAB] Mode: WALLS (Classic)"
		modeColor = rl.Orange
	}
	drawCenteredText(modeText, 320, 20, modeColor)

	drawCenteredText(fmt.Sprintf("HIGH SCORE: %04d", highScore), 375, 22, rl.Gold)
	drawCenteredText("v1.2.0  |  by JusiX (@jusix08062004)", 430, 17, rl.Color{R: 135, G: 195, B: 150, A: 255})
	drawCenteredText("WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute", 540, 16, rl.LightGray)

	audStr := "ON"
	if muted {
		audStr = "MUTED"
	}
	drawCenteredText(fmt.Sprintf("[F11] Fullscreen   |   Audio: %s   |   [ESC] Exit", audStr), 575, 15, rl.Gray)
}

func (r *Renderer) drawBoardAndWorld(w *SnakeWorld, state GameState, highScore int32, muted bool) {
	var shakeX, shakeY float32
	if w.ShakeTimer > 0 {
		mag := float64((w.ShakeTimer / 0.28) * 6.0)
		shakeX = float32(math.Sin(float64(w.ElapsedTime)*75.0) * mag)
		shakeY = float32(math.Cos(float64(w.ElapsedTime)*63.0) * mag)
	}

	rl.DrawTextureRec(
		r.boardBgTex.Texture,
		rl.Rectangle{X: 0, Y: 0, Width: float32(BoardSize), Height: -float32(BoardSize)},
		rl.Vector2{X: shakeX, Y: shakeY},
		rl.White,
	)

	if w.Mode == ModeWalls {
		rl.DrawRectangleLinesEx(
			rl.Rectangle{X: shakeX, Y: shakeY, Width: float32(BoardSize), Height: float32(BoardSize)},
			4.0,
			rl.Color{R: 220, G: 75, B: 55, A: 220},
		)
	}

	cellF := float32(CellSize)
	fruitPulse := float32(1.0 + 0.06*math.Sin(float64(w.ElapsedTime)*5.0))
	fruitSize := cellF * fruitPulse
	rl.DrawTexturePro(
		r.spriteSheet,
		r.fruitSource,
		rl.Rectangle{
			X:      (float32(w.Fruit.X)+0.5)*cellF + shakeX,
			Y:      (float32(w.Fruit.Y)+0.5)*cellF + shakeY,
			Width:  fruitSize,
			Height: fruitSize,
		},
		rl.Vector2{X: fruitSize * 0.5, Y: fruitSize * 0.5},
		0,
		rl.White,
	)

	if w.BonusActive {
		bPulse := float32(1.05 + 0.10*math.Sin(float64(w.ElapsedTime)*9.0))
		bSize := cellF * bPulse
		alpha := float32(1.0)
		if w.BonusTimer < 2.0 {
			alpha = float32(0.45 + 0.55*math.Sin(float64(w.BonusTimer)*14.0))
		}
		cx := (float32(w.BonusFruit.X)+0.5)*cellF + shakeX
		cy := (float32(w.BonusFruit.Y)+0.5)*cellF + shakeY

		rl.DrawCircle(int32(cx), int32(cy), cellF*0.55, rl.Fade(rl.Gold, 0.28*alpha))
		rl.DrawTexturePro(
			r.spriteSheet,
			r.fruitSource,
			rl.Rectangle{X: cx, Y: cy, Width: bSize, Height: bSize},
			rl.Vector2{X: bSize * 0.5, Y: bSize * 0.5},
			0,
			rl.Fade(rl.Gold, alpha),
		)

		ratio := w.BonusTimer / BonusLifetimeSec
		if ratio < 0 {
			ratio = 0
		} else if ratio > 1 {
			ratio = 1
		}
		rl.DrawRectangle(
			w.BonusFruit.X*CellSize+3+int32(shakeX),
			w.BonusFruit.Y*CellSize+CellSize-4+int32(shakeY),
			int32(float32(CellSize-6)*ratio),
			3,
			rl.Gold,
		)
	}

	tailLen := len(w.Tail)
	for i := 0; i < tailLen; i++ {
		seg := w.Tail[i]
		destRec := rl.Rectangle{
			X:      (float32(seg.X)+0.5)*cellF + shakeX,
			Y:      (float32(seg.Y)+0.5)*cellF + shakeY,
			Width:  cellF,
			Height: cellF,
		}
		origin := rl.Vector2{X: cellF * 0.5, Y: cellF * 0.5}
		currentDir := seg.Dir
		nextDir := currentDir
		if i < tailLen-1 {
			nextDir = w.Tail[i+1].Dir
		}
		currentSource := r.bodyStraightSource
		var rotation float32

		if i == tailLen-1 {
			currentSource = r.bodyTailSource
			switch currentDir {
			case DirDown:
				rotation = 180
			case DirLeft:
				rotation = 270
			case DirRight:
				rotation = 90
			}
		} else if currentDir == nextDir {
			if currentDir == DirLeft || currentDir == DirRight {
				rotation = 90
			}
		} else {
			if (nextDir == DirUp && currentDir == DirRight) || (nextDir == DirLeft && currentDir == DirDown) {
				currentSource = r.bodyCornerTL
			} else if (nextDir == DirUp && currentDir == DirLeft) || (nextDir == DirRight && currentDir == DirDown) {
				currentSource = r.bodyCornerTR
			} else if (nextDir == DirDown && currentDir == DirRight) || (nextDir == DirLeft && currentDir == DirUp) {
				currentSource = r.bodyCornerBL
			} else if (nextDir == DirDown && currentDir == DirLeft) || (nextDir == DirRight && currentDir == DirUp) {
				currentSource = r.bodyCornerBR
			}
		}

		rl.DrawTexturePro(r.spriteSheet, currentSource, destRec, origin, rotation, rl.White)
	}

	var headAngle float32
	switch w.Head.Dir {
	case DirRight:
		headAngle = 90
	case DirDown:
		headAngle = 180
	case DirLeft:
		headAngle = 270
	}
	destHead := rl.Rectangle{
		X:      (float32(w.Head.X)+0.5)*cellF + shakeX,
		Y:      (float32(w.Head.Y)+0.5)*cellF + shakeY,
		Width:  cellF,
		Height: cellF,
	}
	headOrigin := rl.Vector2{X: cellF * 0.5, Y: cellF * 0.5}
	headSrc := r.headSource
	if state == StateGameOver {
		headSrc = r.headDeadSource
	}
	rl.DrawTexturePro(r.spriteSheet, headSrc, destHead, headOrigin, headAngle+180.0, rl.White)

	for _, p := range w.Particles {
		a := p.Life / p.MaxLife
		if a < 0 {
			a = 0
		} else if a > 1 {
			a = 1
		}
		rl.DrawCircle(int32(p.X+shakeX), int32(p.Y+shakeY), p.Radius*a, rl.Color{R: p.R, G: p.G, B: p.B, A: uint8(255 * a)})
	}

	for _, ft := range w.Popups {
		a := ft.Life / ft.MaxLife
		if a < 0 {
			a = 0
		} else if a > 1 {
			a = 1
		}
		col := rl.RayWhite
		if ft.IsBonus {
			col = rl.Gold
		}
		col.A = uint8(255 * a)
		txt := fmt.Sprintf("+%d", ft.Points)
		tw := rl.MeasureText(txt, 18)
		rl.DrawText(txt, int32(ft.X-float32(tw)*0.5+shakeX), int32(ft.Y+shakeY), 18, col)
	}

	rl.DrawRectangle(0, BoardSize, GameWidth, HudHeight, rl.Color{R: 14, G: 18, B: 22, A: 255})
	rl.DrawLine(0, BoardSize, GameWidth, BoardSize, rl.Color{R: 45, G: 70, B: 55, A: 255})

	rl.DrawText(fmt.Sprintf("SCORE: %04d", w.Score), 14, BoardSize+10, 20, rl.RayWhite)
	rl.DrawText(fmt.Sprintf("SPD: %d%%", w.SpeedPercent()), 170, BoardSize+10, 20, rl.Green)
	rl.DrawText(fmt.Sprintf("BEST: %04d", highScore), 290, BoardSize+10, 20, rl.Gold)

	if w.Mode == ModeWrap {
		rl.DrawText("WRAP", 445, BoardSize+11, 18, rl.SkyBlue)
	} else {
		rl.DrawText("WALL", 445, BoardSize+11, 18, rl.Orange)
	}
	if muted {
		rl.DrawText("[MUTE]", 512, BoardSize+11, 18, rl.Red)
	} else {
		rl.DrawText("[SND]", 512, BoardSize+11, 18, rl.LightGray)
	}
}

func (r *Renderer) drawOverlay(state GameState, score, highScore int32) {
	rl.DrawRectangle(0, 0, BoardSize, BoardSize, rl.Fade(rl.Black, 0.65))
	cy := int32(BoardSize / 2)

	if state == StatePaused {
		drawCenteredText("PAUSED", cy-50, 38, rl.RayWhite)
		drawCenteredText("[ENTER / P / SPACE] Resume", cy+10, 20, rl.LightGray)
		drawCenteredText("[M] Main Menu", cy+42, 20, rl.Gray)
		return
	}

	isWin := state == StateVictory
	title := "GAME OVER"
	titleCol := rl.Red
	if isWin {
		title = "YOU WIN!"
		titleCol = rl.Gold
	}
	drawCenteredText(title, cy-65, 40, titleCol)
	drawCenteredText(fmt.Sprintf("SCORE: %d   |   BEST: %d", score, highScore), cy-10, 22, rl.RayWhite)
	drawCenteredText("[ENTER] Play Again", cy+35, 20, rl.Green)
	drawCenteredText("[M / ESC] Main Menu", cy+68, 20, rl.LightGray)
}

func (r *Renderer) Draw(w *SnakeWorld, state GameState, menuMode GameMode, highScore int32, muted bool) {
	rl.BeginTextureMode(r.canvas)
	rl.ClearBackground(rl.DarkGray)
	if state == StateMenu {
		r.drawMenu(menuMode, highScore, muted, w.ElapsedTime)
	} else {
		r.drawBoardAndWorld(w, state, highScore, muted)
		if state == StatePaused || state == StateGameOver || state == StateVictory {
			r.drawOverlay(state, w.Score, highScore)
		}
	}
	rl.EndTextureMode()

	rl.BeginDrawing()
	rl.ClearBackground(rl.Black)

	sw := float32(rl.GetScreenWidth())
	sh := float32(rl.GetScreenHeight())
	gw := float32(GameWidth)
	gh := float32(GameHeight)
	scale := float32(math.Min(float64(sw/gw), float64(sh/gh)))
	destW := gw * scale
	destH := gh * scale
	offsetX := (sw - destW) * 0.5
	offsetY := (sh - destH) * 0.5

	src := rl.Rectangle{
		X:      0,
		Y:      0,
		Width:  float32(r.canvas.Texture.Width),
		Height: -float32(r.canvas.Texture.Height),
	}
	dest := rl.Rectangle{X: offsetX, Y: offsetY, Width: destW, Height: destH}
	rl.DrawTexturePro(r.canvas.Texture, src, dest, rl.Vector2{}, 0, rl.White)
	rl.EndDrawing()
}
