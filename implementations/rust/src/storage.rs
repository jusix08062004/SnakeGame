use std::fs;
use std::path::PathBuf;

use crate::types::GameMode;

fn score_path(mode: GameMode) -> PathBuf {
    let fname = match mode {
        GameMode::Wrap => "highscore.txt",
        GameMode::Walls => "highscore_walls.txt",
    };
    std::env::current_exe()
        .ok()
        .and_then(|p| p.parent().map(|d| d.join(fname)))
        .unwrap_or_else(|| PathBuf::from(fname))
}

pub fn load_high_score(mode: GameMode) -> i32 {
    fs::read_to_string(score_path(mode))
        .ok()
        .and_then(|s| s.trim().parse::<i32>().ok())
        .filter(|&v| v >= 0)
        .unwrap_or(0)
}

pub fn save_high_score(mode: GameMode, score: i32) {
    if score < 0 {
        return;
    }
    let _ = fs::write(score_path(mode), score.to_string());
}
