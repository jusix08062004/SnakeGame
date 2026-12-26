use lib $*PROGRAM.parent.add('lib').Str;
use Snake::Config;
use Snake::Bridge;
use Snake::World;
use Snake::Storage;
use Snake::Audio;
use Snake::Renderer;

class SnakeGame {
    has Int $!state = STATE_MENU;
    has Int $!selected-mode = MODE_WRAP;
    has Int $!high-score = 0;
    has Bool $!exit-requested = False;
    has AudioManager $!audio;
    has Renderer $!renderer;
    has SnakeWorld $!world;

    submethod TWEAK() {
        rl-init-all(GAME_WIDTH, GAME_HEIGHT, 'Raku++ Snake Game');
        $!audio = AudioManager.new;
        $!renderer = Renderer.new;
        $!world = SnakeWorld.new;
        $!high-score = load-high-score($!selected-mode);
        $!world.reset($!selected-mode);
    }

    method shutdown() {
        rl-shutdown-all();
    }

    method !start-new-run() {
        $!high-score = load-high-score($!selected-mode);
        $!world.reset($!selected-mode);
        $!audio.start-music();
        $!state = STATE_PLAYING;
    }

    method handle-events() {
        rl-toggle-fullscreen() if rl-is-key-pressed(KEY_F11) != 0;
        $!audio.toggle-mute()  if rl-is-key-pressed(KEY_V) != 0;

        if $!state == STATE_MENU {
            if rl-is-key-pressed(KEY_TAB) != 0 {
                $!selected-mode = $!selected-mode == MODE_WRAP ?? MODE_WALLS !! MODE_WRAP;
                $!high-score = load-high-score($!selected-mode);
            }
            if rl-is-key-pressed(KEY_ENTER) != 0 || rl-is-key-pressed(KEY_SPACE) != 0 {
                self!start-new-run();
            }
            $!exit-requested = True if rl-is-key-pressed(KEY_ESCAPE) != 0;
        }
        elsif $!state == STATE_PLAYING {
            if rl-is-key-pressed(KEY_ESCAPE) != 0 || rl-is-key-pressed(KEY_P) != 0 {
                $!state = STATE_PAUSED;
                $!audio.pause-music();
                return;
            }
            $!world.queue-direction(DIR_LEFT)  if rl-is-key-pressed(KEY_A) != 0 || rl-is-key-pressed(KEY_LEFT) != 0;
            $!world.queue-direction(DIR_RIGHT) if rl-is-key-pressed(KEY_D) != 0 || rl-is-key-pressed(KEY_RIGHT) != 0;
            $!world.queue-direction(DIR_UP)    if rl-is-key-pressed(KEY_W) != 0 || rl-is-key-pressed(KEY_UP) != 0;
            $!world.queue-direction(DIR_DOWN)  if rl-is-key-pressed(KEY_S) != 0 || rl-is-key-pressed(KEY_DOWN) != 0;
        }
        elsif $!state == STATE_PAUSED {
            if rl-is-key-pressed(KEY_ESCAPE) != 0 || rl-is-key-pressed(KEY_P) != 0 ||
               rl-is-key-pressed(KEY_ENTER) != 0 || rl-is-key-pressed(KEY_SPACE) != 0 {
                $!state = STATE_PLAYING;
                $!audio.resume-music();
            } elsif rl-is-key-pressed(KEY_M) != 0 {
                $!audio.stop-music();
                $!state = STATE_MENU;
            }
        }
        elsif $!state == STATE_GAMEOVER || $!state == STATE_VICTORY {
            if rl-is-key-pressed(KEY_ENTER) != 0 {
                self!start-new-run();
            } elsif rl-is-key-pressed(KEY_M) != 0 || rl-is-key-pressed(KEY_ESCAPE) != 0 {
                $!audio.stop-music();
                $!state = STATE_MENU;
            }
        }
    }

    method update(Num $dt) {
        $!audio.update();

        my $events = StepEvents.new;
        if $!state == STATE_MENU {
            $!world.update($dt, $events);
            return;
        }

        if $!state != STATE_PLAYING {
            if $!state == STATE_GAMEOVER || $!state == STATE_VICTORY {
                $!world.update($dt, $events);
            }
            return;
        }

        $!world.update($dt, $events);

        if $events.ate-fruit || $events.ate-bonus {
            $!audio.play-eat();
            if $!world.score > $!high-score {
                $!high-score = $!world.score;
                save-high-score($!selected-mode, $!high-score);
            }
        }

        if $events.crashed {
            $!audio.stop-music();
            $!audio.play-game-over();
            if $!world.score > $!high-score {
                $!high-score = $!world.score;
                save-high-score($!selected-mode, $!high-score);
            }
            $!state = STATE_GAMEOVER;
        } elsif $events.won {
            $!audio.stop-music();
            if $!world.score > $!high-score {
                $!high-score = $!world.score;
                save-high-score($!selected-mode, $!high-score);
            }
            $!state = STATE_VICTORY;
        }
    }

    method draw() {
        $!renderer.draw($!world, $!state, $!selected-mode, $!high-score, $!audio.muted);
    }

    method should-close(--> Bool) {
        return $!exit-requested || rl-window-should-close() != 0;
    }
}

my $game = SnakeGame.new;
LEAVE { $game.shutdown() }

while !$game.should-close() {
    $game.handle-events();
    $game.update(rl-get-frame-time());
    $game.draw();
}
