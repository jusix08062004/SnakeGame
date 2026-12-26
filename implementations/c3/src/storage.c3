module snake::storage;
import snake::types;
import raylib55::rl;
import std::io::file;

fn String get_score_path(GameMode mode) @local {
    ZString app_dir = rl::get_application_directory();
    String dir_str = app_dir.str_view();
    String file_name = (mode == GameMode.WRAP) ? "highscore.txt" : "highscore_walls.txt";
    return string::tformat("%s%s", dir_str, file_name);
}

fn int load_high_score(GameMode mode) => @pool() {
    String path = get_score_path(mode);
    char[]? data = file::load_temp(path);
    if (catch data) return 0;

    String text = ((String)data).trim();
    int? parsed = text.to_int();
    if (catch parsed) return 0;
    return (parsed >= 0) ? parsed : 0;
}

fn void save_high_score(GameMode mode, int score) => @pool() {
    if (score < 0) return;
    String path = get_score_path(mode);
    String content = string::tformat("%d", score);
    (void)file::save(path, content);
}
