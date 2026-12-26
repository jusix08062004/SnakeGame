namespace SnakeGame_C_Sharp;

/// <summary>
/// Safe executable-relative persistence for mode-specific high scores.
/// </summary>
internal static class HighScoreStorage
{
    private static string GetScorePath(GameMode mode)
    {
        string fileName = mode == GameMode.Wrap ? "highscore.txt" : "highscore_walls.txt";
        return Path.Combine(AppContext.BaseDirectory, fileName);
    }

    public static int Load(GameMode mode)
    {
        try
        {
            string path = GetScorePath(mode);
            if (!File.Exists(path)) return 0;

            string raw = File.ReadAllText(path).Trim();
            return int.TryParse(raw, out int parsed) && parsed >= 0 ? parsed : 0;
        }
        catch
        {
            return 0;
        }
    }

    public static void Save(GameMode mode, int score)
    {
        if (score < 0) return;
        try
        {
            File.WriteAllText(GetScorePath(mode), score.ToString());
        }
        catch
        {
            // Ignore non-fatal file I/O errors during gameplay.
        }
    }
}
