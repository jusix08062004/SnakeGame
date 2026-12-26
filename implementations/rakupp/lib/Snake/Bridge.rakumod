unit module Snake::Bridge;
use NativeCall;

sub bridge-lib(--> Str) {
    my $local = $*PROGRAM.parent.add('raylib_raku_bridge.dll');
    return $local.e ?? ~$local !! 'raylib_raku_bridge.dll';
}

sub rl-init-all(int32, int32, Str)
    is native(&bridge-lib) is symbol('rl_init_all') is export {*}
sub rl-shutdown-all()
    is native(&bridge-lib) is symbol('rl_shutdown_all') is export {*}
sub rl-window-should-close(--> int32)
    is native(&bridge-lib) is symbol('rl_window_should_close') is export {*}
sub rl-is-key-pressed(int32 --> int32)
    is native(&bridge-lib) is symbol('rl_is_key_pressed') is export {*}
sub rl-toggle-fullscreen()
    is native(&bridge-lib) is symbol('rl_toggle_fullscreen') is export {*}
sub rl-get-frame-time(--> num64)
    is native(&bridge-lib) is symbol('rl_get_frame_time') is export {*}
sub rl-get-random(int32, int32 --> int32)
    is native(&bridge-lib) is symbol('rl_get_random') is export {*}
sub rl-app-dir(--> Str)
    is native(&bridge-lib) is symbol('rl_app_dir') is export {*}

sub rl-begin-canvas(int32, int32, int32)
    is native(&bridge-lib) is symbol('rl_begin_canvas') is export {*}
sub rl-draw-menu-bg()
    is native(&bridge-lib) is symbol('rl_draw_menu_bg') is export {*}
sub rl-draw-board-bg(num64, num64)
    is native(&bridge-lib) is symbol('rl_draw_board_bg') is export {*}
sub rl-present-canvas(int32, int32)
    is native(&bridge-lib) is symbol('rl_present_canvas') is export {*}
sub rl-draw-rect(int32, int32, int32, int32, int32, int32, int32, int32)
    is native(&bridge-lib) is symbol('rl_draw_rect') is export {*}
sub rl-draw-rect-lines(num64, num64, num64, num64, num64, int32, int32, int32, int32)
    is native(&bridge-lib) is symbol('rl_draw_rect_lines') is export {*}
sub rl-draw-line(int32, int32, int32, int32, int32, int32, int32, int32)
    is native(&bridge-lib) is symbol('rl_draw_line') is export {*}
sub rl-draw-circle(int32, int32, num64, int32, int32, int32, int32)
    is native(&bridge-lib) is symbol('rl_draw_circle') is export {*}
sub rl-draw-sprite(int32, num64, num64, num64, num64, num64, num64, num64, int32, int32, int32, int32)
    is native(&bridge-lib) is symbol('rl_draw_sprite') is export {*}
sub rl-draw-text(Str, int32, int32, int32, int32, int32, int32, int32)
    is native(&bridge-lib) is symbol('rl_draw_text') is export {*}
sub rl-measure-text(Str, int32 --> int32)
    is native(&bridge-lib) is symbol('rl_measure_text') is export {*}

sub rl-audio-update()
    is native(&bridge-lib) is symbol('rl_audio_update') is export {*}
sub rl-audio-start-music()
    is native(&bridge-lib) is symbol('rl_audio_start_music') is export {*}
sub rl-audio-pause-music()
    is native(&bridge-lib) is symbol('rl_audio_pause_music') is export {*}
sub rl-audio-resume-music()
    is native(&bridge-lib) is symbol('rl_audio_resume_music') is export {*}
sub rl-audio-stop-music()
    is native(&bridge-lib) is symbol('rl_audio_stop_music') is export {*}
sub rl-audio-play-eat()
    is native(&bridge-lib) is symbol('rl_audio_play_eat') is export {*}
sub rl-audio-play-gameover()
    is native(&bridge-lib) is symbol('rl_audio_play_gameover') is export {*}
sub rl-audio-set-volume(num64)
    is native(&bridge-lib) is symbol('rl_audio_set_volume') is export {*}
