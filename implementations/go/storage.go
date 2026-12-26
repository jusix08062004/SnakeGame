package main

import (
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

func highScorePath(mode GameMode) string {
	fname := "highscore.txt"
	if mode == ModeWalls {
		fname = "highscore_walls.txt"
	}
	exe, err := os.Executable()
	if err != nil {
		return fname
	}
	return filepath.Join(filepath.Dir(exe), fname)
}

func LoadHighScore(mode GameMode) int32 {
	data, err := os.ReadFile(highScorePath(mode))
	if err != nil {
		return 0
	}
	val, err := strconv.Atoi(strings.TrimSpace(string(data)))
	if err != nil || val < 0 {
		return 0
	}
	return int32(val)
}

func SaveHighScore(mode GameMode, score int32) {
	if score < 0 {
		return
	}
	_ = os.WriteFile(highScorePath(mode), []byte(strconv.Itoa(int(score))), 0o644)
}
