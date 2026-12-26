package main

import (
	"math"

	rl "github.com/gen2brain/raylib-go/raylib"
)

type SnakeWorld struct {
	Mode         GameMode
	Head         Segment
	Tail         []Segment
	DirQueue     []Direction
	Fruit        Cell
	BonusFruit   Cell
	BonusActive  bool
	BonusTimer   float32
	Score        int32
	ApplesEaten  int32
	StepInterval float32
	StepTimer    float32
	ElapsedTime  float32
	ShakeTimer   float32
	Particles    []Particle
	Popups       []FloatingText
}

func NewSnakeWorld() *SnakeWorld {
	w := &SnakeWorld{}
	w.Reset(ModeWrap)
	return w
}

func isOpposite(a, b Direction) bool {
	return (a == DirLeft && b == DirRight) ||
		(a == DirRight && b == DirLeft) ||
		(a == DirUp && b == DirDown) ||
		(a == DirDown && b == DirUp)
}

func randFloat() float32 {
	return float32(rl.GetRandomValue(0, 1000)) / 1000.0
}

func (w *SnakeWorld) Reset(mode GameMode) {
	w.Mode = mode
	w.Head = Segment{X: GridCols / 2, Y: GridRows / 2, Dir: DirStop}
	w.Tail = []Segment{
		{X: w.Head.X, Y: w.Head.Y + 1, Dir: DirUp},
		{X: w.Head.X, Y: w.Head.Y + 2, Dir: DirUp},
	}
	w.DirQueue = w.DirQueue[:0]
	w.Score = 0
	w.ApplesEaten = 0
	w.StepInterval = BaseStepSec
	w.StepTimer = 0
	w.ElapsedTime = 0
	w.ShakeTimer = 0
	w.BonusActive = false
	w.BonusTimer = 0
	w.Particles = w.Particles[:0]
	w.Popups = w.Popups[:0]
	w.spawnFruit()
}

func (w *SnakeWorld) isCellOccupied(x, y int32, includeHead, ignoreLastTail bool) bool {
	if includeHead && w.Head.X == x && w.Head.Y == y {
		return true
	}
	limit := len(w.Tail)
	if ignoreLastTail && limit > 0 {
		limit--
	}
	for i := 0; i < limit; i++ {
		if w.Tail[i].X == x && w.Tail[i].Y == y {
			return true
		}
	}
	return false
}

func (w *SnakeWorld) findFreeCell(avoidFruit, avoidBonus bool) (Cell, bool) {
	free := make([]Cell, 0, GridCols*GridRows)
	for y := int32(0); y < GridRows; y++ {
		for x := int32(0); x < GridCols; x++ {
			if w.isCellOccupied(x, y, true, false) {
				continue
			}
			if avoidFruit && w.Fruit.X == x && w.Fruit.Y == y {
				continue
			}
			if avoidBonus && w.BonusActive && w.BonusFruit.X == x && w.BonusFruit.Y == y {
				continue
			}
			free = append(free, Cell{X: x, Y: y})
		}
	}
	if len(free) == 0 {
		return Cell{}, false
	}
	idx := rl.GetRandomValue(0, int32(len(free)-1))
	return free[idx], true
}

func (w *SnakeWorld) spawnFruit() {
	if c, ok := w.findFreeCell(false, true); ok {
		w.Fruit = c
	}
}

func (w *SnakeWorld) spawnBonusFruit() {
	if c, ok := w.findFreeCell(true, false); ok {
		w.BonusFruit = c
		w.BonusActive = true
		w.BonusTimer = BonusLifetimeSec
	}
}

func (w *SnakeWorld) QueueDirection(nextDir Direction) {
	if nextDir == DirStop || len(w.DirQueue) >= 2 {
		return
	}
	effective := w.Head.Dir
	if len(w.DirQueue) > 0 {
		effective = w.DirQueue[len(w.DirQueue)-1]
	}
	if effective == DirStop && nextDir == DirDown {
		return
	}
	if nextDir == effective || isOpposite(nextDir, effective) {
		return
	}
	w.DirQueue = append(w.DirQueue, nextDir)
}

func (w *SnakeWorld) spawnParticles(gx, gy int32, r, g, b uint8, count int) {
	cx := (float32(gx) + 0.5) * float32(CellSize)
	cy := (float32(gy) + 0.5) * float32(CellSize)
	for i := 0; i < count && len(w.Particles) < MaxParticles; i++ {
		angle := float64(randFloat()) * 2.0 * math.Pi
		speed := float64(55.0 + randFloat()*145.0)
		maxLife := float32(0.28 + randFloat()*0.28)
		w.Particles = append(w.Particles, Particle{
			X:       cx,
			Y:       cy,
			VX:      float32(math.Cos(angle) * speed),
			VY:      float32(math.Sin(angle) * speed),
			Life:    maxLife,
			MaxLife: maxLife,
			Radius:  2.0 + randFloat()*3.5,
			R:       r,
			G:       g,
			B:       b,
		})
	}
}

func (w *SnakeWorld) spawnPopup(gx, gy, points int32, isBonus bool) {
	if len(w.Popups) >= MaxPopups {
		return
	}
	w.Popups = append(w.Popups, FloatingText{
		X:       (float32(gx) + 0.5) * float32(CellSize),
		Y:       (float32(gy) + 0.2) * float32(CellSize),
		VY:      -38.0,
		Life:    0.75,
		MaxLife: 0.75,
		Points:  points,
		IsBonus: isBonus,
	})
}

func (w *SnakeWorld) updateVisualFX(dt float32) {
	for i := 0; i < len(w.Particles); {
		p := &w.Particles[i]
		p.X += p.VX * dt
		p.Y += p.VY * dt
		p.VX *= 0.94
		p.VY *= 0.94
		p.Life -= dt
		if p.Life <= 0 {
			w.Particles[i] = w.Particles[len(w.Particles)-1]
			w.Particles = w.Particles[:len(w.Particles)-1]
		} else {
			i++
		}
	}

	for i := 0; i < len(w.Popups); {
		ft := &w.Popups[i]
		ft.Y += ft.VY * dt
		ft.Life -= dt
		if ft.Life <= 0 {
			w.Popups[i] = w.Popups[len(w.Popups)-1]
			w.Popups = w.Popups[:len(w.Popups)-1]
		} else {
			i++
		}
	}

	if w.ShakeTimer > 0 {
		w.ShakeTimer -= dt
		if w.ShakeTimer < 0 {
			w.ShakeTimer = 0
		}
	}
}

func (w *SnakeWorld) stepOnce() StepEvents {
	var ev StepEvents
	stepDir := w.Head.Dir
	if len(w.DirQueue) > 0 {
		stepDir = w.DirQueue[0]
		w.DirQueue = w.DirQueue[1:]
	}
	if stepDir == DirStop {
		return ev
	}

	nx, ny := w.Head.X, w.Head.Y
	switch stepDir {
	case DirLeft:
		nx--
	case DirRight:
		nx++
	case DirUp:
		ny--
	case DirDown:
		ny++
	}

	if w.Mode == ModeWalls {
		if nx < 0 || nx >= GridCols || ny < 0 || ny >= GridRows {
			ev.Crashed = true
			w.ShakeTimer = 0.28
			w.spawnParticles(w.Head.X, w.Head.Y, 255, 70, 60, 22)
			return ev
		}
	} else {
		nx = (nx + GridCols) % GridCols
		ny = (ny + GridRows) % GridRows
	}

	willEatFruit := (nx == w.Fruit.X && ny == w.Fruit.Y)
	willEatBonus := (w.BonusActive && nx == w.BonusFruit.X && ny == w.BonusFruit.Y)
	willGrow := willEatFruit || willEatBonus

	if w.isCellOccupied(nx, ny, false, !willGrow) {
		ev.Crashed = true
		w.ShakeTimer = 0.28
		w.spawnParticles(w.Head.X, w.Head.Y, 255, 70, 60, 22)
		return ev
	}

	w.Head.Dir = stepDir
	prevX, prevY, prevDir := w.Head.X, w.Head.Y, w.Head.Dir
	oldLastX, oldLastY := w.Tail[len(w.Tail)-1].X, w.Tail[len(w.Tail)-1].Y

	w.Head.X = nx
	w.Head.Y = ny

	for i := len(w.Tail) - 1; i >= 1; i-- {
		w.Tail[i] = w.Tail[i-1]
	}
	w.Tail[0] = Segment{X: prevX, Y: prevY, Dir: prevDir}

	if willGrow {
		w.Tail = append(w.Tail, Segment{
			X:   oldLastX,
			Y:   oldLastY,
			Dir: w.Tail[len(w.Tail)-1].Dir,
		})
	}

	if willEatFruit {
		ev.AteFruit = true
		w.Score += 10
		w.ApplesEaten++
		w.spawnParticles(nx, ny, 255, 75, 55, 14)
		w.spawnPopup(nx, ny, 10, false)
		w.StepInterval = BaseStepSec - float32(w.ApplesEaten)*SpeedAccelPerApple
		if w.StepInterval < MinStepSec {
			w.StepInterval = MinStepSec
		}
		if 1+len(w.Tail) >= GridCols*GridRows {
			ev.Won = true
			w.spawnParticles(nx, ny, 255, 220, 60, 32)
			return ev
		}
		w.spawnFruit()
		if !w.BonusActive && (w.ApplesEaten%5 == 0) {
			w.spawnBonusFruit()
		}
	}

	if willEatBonus {
		ev.AteBonus = true
		w.Score += 30
		w.BonusActive = false
		w.spawnParticles(nx, ny, 255, 215, 45, 20)
		w.spawnPopup(nx, ny, 30, true)
	}

	return ev
}

func (w *SnakeWorld) Update(dt float32, isPlaying bool) StepEvents {
	w.ElapsedTime += dt
	w.updateVisualFX(dt)
	if !isPlaying {
		return StepEvents{}
	}

	if w.BonusActive {
		w.BonusTimer -= dt
		if w.BonusTimer <= 0 {
			w.BonusActive = false
		}
	}

	if w.Head.Dir == DirStop {
		if len(w.DirQueue) > 0 {
			w.StepTimer = 0
			return w.stepOnce()
		}
		return StepEvents{}
	}

	w.StepTimer += dt
	if w.StepTimer >= w.StepInterval {
		w.StepTimer -= w.StepInterval
		return w.stepOnce()
	}
	return StepEvents{}
}

func (w *SnakeWorld) SpeedPercent() int32 {
	if w.Head.Dir == DirStop {
		return 0
	}
	num := BaseStepSec - w.StepInterval
	den := BaseStepSec - MinStepSec
	pct := int32(100.0 * (0.25 + 0.75*(num/den)))
	if pct > 100 {
		return 100
	}
	if pct < 0 {
		return 0
	}
	return pct
}
