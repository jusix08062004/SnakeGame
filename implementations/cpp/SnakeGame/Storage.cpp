#include "Storage.h"
#include <raylib.h>
#include <filesystem>
#include <fstream>
#include <string>

namespace snake {

namespace {
std::filesystem::path GetScorePath(GameMode mode) {
    const char* appDir = GetApplicationDirectory();
    std::filesystem::path base = appDir ? std::filesystem::path(appDir) : std::filesystem::current_path();
    const char* fileName = (mode == GameMode::WRAP) ? "highscore.txt" : "highscore_walls.txt";
    return base / fileName;
}
} // namespace

int HighScoreStorage::Load(GameMode mode) {
    std::ifstream file(GetScorePath(mode));
    if (!file.is_open()) return 0;

    int value = 0;
    if (!(file >> value) || value < 0) {
        return 0;
    }
    return value;
}

void HighScoreStorage::Save(GameMode mode, int score) {
    if (score < 0) return;
    std::ofstream file(GetScorePath(mode), std::ios::trunc);
    if (file.is_open()) {
        file << score;
    }
}

} // namespace snake
