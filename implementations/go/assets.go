package main

import _ "embed"

//go:embed resources/snake.png
var iconPNGData []byte

//go:embed resources/snake_body.png
var spriteSheetPNGData []byte

//go:embed resources/eat.wav
var eatWAVData []byte

//go:embed resources/gameover.wav
var gameOverWAVData []byte

//go:embed resources/background.mp3
var bgMP3Data []byte
