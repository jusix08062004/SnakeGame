#pragma once
#include "Config.h"

namespace snake {

/// Safe executable-relative persistence for mode-specific high scores.
class HighScoreStorage {
public:
    static int Load(GameMode mode);
    static void Save(GameMode mode, int score);
};

} // namespace snake
