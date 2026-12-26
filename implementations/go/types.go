package main

const (
	GridCols            = 20
	GridRows            = 20
	CellSize            = 30
	BoardSize           = GridCols * CellSize // 600
	HudHeight           = 40
	GameWidth           = BoardSize
	GameHeight          = BoardSize + HudHeight // 640
	BaseStepSec         = float32(0.145)
	MinStepSec          = float32(0.068)
	SpeedAccelPerApple  = float32(0.0022)
	BonusLifetimeSec    = float32(6.5)
	MaxParticles        = 96
	MaxPopups           = 16
)

type Direction int

const (
	DirStop Direction = iota
	DirLeft
	DirRight
	DirUp
	DirDown
)

type GameMode int

const (
	ModeWrap GameMode = iota
	ModeWalls
)

type GameState int

const (
	StateMenu GameState = iota
	StatePlaying
	StatePaused
	StateGameOver
	StateVictory
)

type Segment struct {
	X   int32
	Y   int32
	Dir Direction
}

type Cell struct {
	X int32
	Y int32
}

type Particle struct {
	X, Y       float32
	VX, VY     float32
	Life       float32
	MaxLife    float32
	Radius     float32
	R, G, B    uint8
}

type FloatingText struct {
	X, Y    float32
	VY      float32
	Life    float32
	MaxLife float32
	Points  int32
	IsBonus bool
}

type StepEvents struct {
	AteFruit bool
	AteBonus bool
	Crashed  bool
	Won      bool
}
