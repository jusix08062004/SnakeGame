unit module Snake::Audio;
use Snake::Bridge;

class AudioManager is export {
    has Bool $!has-played-gameover = False;
    has Bool $.muted is rw = False;

    method update() { rl-audio-update() }

    method start-music() {
        $!has-played-gameover = False;
        rl-audio-start-music();
    }

    method pause-music()  { rl-audio-pause-music() }
    method resume-music() { rl-audio-resume-music() }
    method stop-music()   { rl-audio-stop-music() }
    method play-eat()     { rl-audio-play-eat() }

    method play-game-over() {
        if !$!has-played-gameover {
            rl-audio-play-gameover();
            $!has-played-gameover = True;
        }
    }

    method toggle-mute() {
        $!muted = !$!muted;
        rl-audio-set-volume($!muted ?? 0e0 !! 1e0);
    }
}
