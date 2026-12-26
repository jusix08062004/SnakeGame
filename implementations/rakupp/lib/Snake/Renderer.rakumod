unit module Snake::Renderer;
use Snake::Config;
use Snake::Bridge;
use Snake::World;

class Renderer is export {
    method draw(SnakeWorld $world, Int $state, Int $menu-mode, Int $high-score, Bool $muted) {
        rl-begin-canvas(80, 80, 80);

        if $state == STATE_MENU {
            self!draw-menu($menu-mode, $high-score, $muted, $world.elapsed-time);
        } else {
            self!draw-board-and-world($world, $state, $high-score, $muted);
            if $state == STATE_PAUSED || $state == STATE_GAMEOVER || $state == STATE_VICTORY {
                self!draw-overlay($state, $world.score, $high-score);
            }
        }

        rl-present-canvas(GAME_WIDTH, GAME_HEIGHT);
    }

    method !draw-menu(Int $menu-mode, Int $high-score, Bool $muted, Num $time) {
        my Int $y = 0;
        while $y < GAME_HEIGHT {
            my Int $g = 18 + ($y * 34 div GAME_HEIGHT);
            rl-draw-rect(0, $y, GAME_WIDTH, 4, 10, $g, 18, 255);
            $y += 4;
        }

        my Num $bob = sin($time * 2.5e0) * 4e0;
        rl-draw-sprite(TILE_HEAD, BOARD_SIZE * 0.5e0 - 36e0, 95e0 + $bob, 72e0, 72e0, 0e0, 0e0, 0e0, 255, 255, 255, 255);

        my Str $title = 'RAKU++ SNAKE GAME';
        rl-draw-text($title, (BOARD_SIZE - rl-measure-text($title, 36)) div 2, 190, 36, 0, 228, 48, 255);

        my Str $start-prompt = 'Press [ENTER] to Start';
        my Int $pulse = Int(190e0 + 65e0 * sin($time * 4e0));
        rl-draw-text($start-prompt, (BOARD_SIZE - rl-measure-text($start-prompt, 22)) div 2, 265, 22, 245, 245, 245, $pulse);

        my Str $mode-text = $menu-mode == MODE_WRAP
            ?? '[TAB] Mode: WRAP (No Walls)'
            !! '[TAB] Mode: WALLS (Classic)';
        if $menu-mode == MODE_WRAP {
            rl-draw-text($mode-text, (BOARD_SIZE - rl-measure-text($mode-text, 20)) div 2, 320, 20, 102, 191, 255, 255);
        } else {
            rl-draw-text($mode-text, (BOARD_SIZE - rl-measure-text($mode-text, 20)) div 2, 320, 20, 255, 161, 0, 255);
        }

        my Str $hs-text = sprintf('HIGH SCORE: %04d', $high-score);
        rl-draw-text($hs-text, (BOARD_SIZE - rl-measure-text($hs-text, 22)) div 2, 375, 22, 255, 203, 0, 255);

        my Str $author-text = 'v1.0  |  by JusiX (@jusix08062004)';
        rl-draw-text($author-text, (BOARD_SIZE - rl-measure-text($author-text, 17)) div 2, 430, 17, 135, 195, 150, 255);

        my Str $controls = 'WASD/Arrows: Move  |  P/ESC: Pause  |  V: Mute';
        rl-draw-text($controls, (BOARD_SIZE - rl-measure-text($controls, 16)) div 2, 540, 16, 200, 200, 200, 255);

        my Str $aud = $muted ?? 'MUTED' !! 'ON';
        my Str $footer = "[F11] Fullscreen   |   Audio: $aud   |   [ESC] Exit";
        rl-draw-text($footer, (BOARD_SIZE - rl-measure-text($footer, 15)) div 2, 575, 15, 130, 130, 130, 255);
    }

    method !draw-board-and-world(SnakeWorld $world, Int $state, Int $high-score, Bool $muted) {
        my Num $shake-x = 0e0;
        my Num $shake-y = 0e0;
        if $world.shake-timer > 0e0 {
            my Num $mag = ($world.shake-timer / 0.28e0) * 6e0;
            $shake-x = sin($world.elapsed-time * 75e0) * $mag;
            $shake-y = cos($world.elapsed-time * 63e0) * $mag;
        }

        my Int $sx = Int($shake-x);
        my Int $sy = Int($shake-y);
        for ^CELL_COUNT -> $row {
            for ^CELL_COUNT -> $col {
                my Bool $even = ($row + $col) %% 2;
                rl-draw-rect(
                    $col * CELL_SIZE + $sx,
                    $row * CELL_SIZE + $sy,
                    CELL_SIZE, CELL_SIZE,
                    $even ?? 38 !! 46,
                    $even ?? 114 !! 132,
                    $even ?? 56 !! 66,
                    255
                );
            }
        }

        if $world.mode == MODE_WALLS {
            rl-draw-rect-lines($shake-x, $shake-y, Num(BOARD_SIZE), Num(BOARD_SIZE), 4e0, 220, 75, 55, 220);
        }

        # Fruit
        my $fruit = $world.fruit;
        my Num $fruit-pulse = 1e0 + 0.06e0 * sin($world.elapsed-time * 5e0);
        my Num $fruit-size = CELL_SIZE * $fruit-pulse;
        rl-draw-sprite(
            TILE_FRUIT,
            ($fruit.x + 0.5e0) * CELL_SIZE + $shake-x,
            ($fruit.y + 0.5e0) * CELL_SIZE + $shake-y,
            $fruit-size, $fruit-size,
            $fruit-size * 0.5e0, $fruit-size * 0.5e0,
            0e0, 255, 255, 255, 255
        );

        # Bonus fruit
        if $world.bonus-active {
            my $bonus = $world.bonus-fruit;
            my Num $b-pulse = 1.05e0 + 0.10e0 * sin($world.elapsed-time * 9e0);
            my Num $b-size = CELL_SIZE * $b-pulse;
            my Num $alpha = $world.bonus-timer < 2e0
                ?? (0.45e0 + 0.55e0 * sin($world.bonus-timer * 14e0))
                !! 1e0;
            my Num $cx = ($bonus.x + 0.5e0) * CELL_SIZE + $shake-x;
            my Num $cy = ($bonus.y + 0.5e0) * CELL_SIZE + $shake-y;

            rl-draw-circle(Int($cx), Int($cy), CELL_SIZE * 0.55e0, 255, 203, 0, Int(70e0 * $alpha));
            rl-draw-sprite(
                TILE_FRUIT,
                $cx, $cy, $b-size, $b-size,
                $b-size * 0.5e0, $b-size * 0.5e0,
                0e0, 255, 203, 0, Int(255e0 * $alpha)
            );

            my Num $ratio = $world.bonus-timer / BONUS_LIFETIME_SEC;
            $ratio = 0e0 if $ratio < 0e0;
            $ratio = 1e0 if $ratio > 1e0;
            rl-draw-rect(
                $bonus.x * CELL_SIZE + 3 + $sx,
                $bonus.y * CELL_SIZE + CELL_SIZE - 4 + $sy,
                Int((CELL_SIZE - 6) * $ratio), 3,
                255, 203, 0, 255
            );
        }

        # Tail & body
        my @tail := $world.tail;
        my Int $tail-len = @tail.elems;
        for ^$tail-len -> $i {
            my $seg = @tail[$i];
            my Int $cur-dir = $seg.dir;
            my Int $next-dir = $i == $tail-len - 1 ?? $cur-dir !! @tail[$i + 1].dir;

            my Int $tile-id = TILE_STRAIGHT;
            my Num $rot = 0e0;

            if $i == $tail-len - 1 {
                $tile-id = TILE_TAIL;
                if    $cur-dir == DIR_UP    { $rot = 0e0 }
                elsif $cur-dir == DIR_DOWN  { $rot = 180e0 }
                elsif $cur-dir == DIR_LEFT  { $rot = 270e0 }
                elsif $cur-dir == DIR_RIGHT { $rot = 90e0 }
            } elsif $cur-dir == $next-dir {
                $rot = 90e0 if $cur-dir == DIR_LEFT || $cur-dir == DIR_RIGHT;
            } else {
                if ($next-dir == DIR_UP && $cur-dir == DIR_RIGHT) || ($next-dir == DIR_LEFT && $cur-dir == DIR_DOWN) {
                    $tile-id = TILE_CORNER_TL;
                } elsif ($next-dir == DIR_UP && $cur-dir == DIR_LEFT) || ($next-dir == DIR_RIGHT && $cur-dir == DIR_DOWN) {
                    $tile-id = TILE_CORNER_TR;
                } elsif ($next-dir == DIR_DOWN && $cur-dir == DIR_RIGHT) || ($next-dir == DIR_LEFT && $cur-dir == DIR_UP) {
                    $tile-id = TILE_CORNER_BL;
                } elsif ($next-dir == DIR_DOWN && $cur-dir == DIR_LEFT) || ($next-dir == DIR_RIGHT && $cur-dir == DIR_UP) {
                    $tile-id = TILE_CORNER_BR;
                }
            }

            rl-draw-sprite(
                $tile-id,
                ($seg.x + 0.5e0) * CELL_SIZE + $shake-x,
                ($seg.y + 0.5e0) * CELL_SIZE + $shake-y,
                Num(CELL_SIZE), Num(CELL_SIZE),
                CELL_SIZE * 0.5e0, CELL_SIZE * 0.5e0,
                $rot, 255, 255, 255, 255
            );
        }

        # Head
        my $head = $world.head;
        my Num $head-angle = 0e0;
        if    $head.dir == DIR_RIGHT { $head-angle = 90e0 }
        elsif $head.dir == DIR_DOWN  { $head-angle = 180e0 }
        elsif $head.dir == DIR_LEFT  { $head-angle = 270e0 }

        my Int $head-tile = $state == STATE_GAMEOVER ?? TILE_HEAD_DEAD !! TILE_HEAD;
        rl-draw-sprite(
            $head-tile,
            ($head.x + 0.5e0) * CELL_SIZE + $shake-x,
            ($head.y + 0.5e0) * CELL_SIZE + $shake-y,
            Num(CELL_SIZE), Num(CELL_SIZE),
            CELL_SIZE * 0.5e0, CELL_SIZE * 0.5e0,
            $head-angle + 180e0, 255, 255, 255, 255
        );

        # Particles
        for $world.particles -> $p {
            my Num $a = $p.life / $p.max-life;
            $a = 0e0 if $a < 0e0;
            $a = 1e0 if $a > 1e0;
            rl-draw-circle(Int($p.x + $shake-x), Int($p.y + $shake-y), $p.radius * $a, $p.r, $p.g, $p.b, Int(255e0 * $a));
        }

        # Popups
        for $world.popups -> $ft {
            my Num $a = $ft.life / $ft.max-life;
            $a = 0e0 if $a < 0e0;
            $a = 1e0 if $a > 1e0;
            my Str $txt = "+{$ft.points}";
            my Int $tw = rl-measure-text($txt, 18);
            if $ft.is-bonus {
                rl-draw-text($txt, Int($ft.x - $tw * 0.5e0 + $shake-x), Int($ft.y + $shake-y), 18, 255, 203, 0, Int(255e0 * $a));
            } else {
                rl-draw-text($txt, Int($ft.x - $tw * 0.5e0 + $shake-x), Int($ft.y + $shake-y), 18, 245, 245, 245, Int(255e0 * $a));
            }
        }

        # HUD
        rl-draw-rect(0, BOARD_SIZE, GAME_WIDTH, HUD_HEIGHT, 14, 18, 22, 255);
        rl-draw-line(0, BOARD_SIZE, GAME_WIDTH, BOARD_SIZE, 45, 70, 55, 255);
        rl-draw-text(sprintf('SCORE: %04d', $world.score), 14, BOARD_SIZE + 10, 20, 245, 245, 245, 255);
        rl-draw-text("SPD: {Int($world.speed-percent)}%", 170, BOARD_SIZE + 10, 20, 0, 228, 48, 255);
        rl-draw-text(sprintf('BEST: %04d', $high-score), 290, BOARD_SIZE + 10, 20, 255, 203, 0, 255);

        if $world.mode == MODE_WRAP {
            rl-draw-text('WRAP', 445, BOARD_SIZE + 11, 18, 102, 191, 255, 255);
        } else {
            rl-draw-text('WALL', 445, BOARD_SIZE + 11, 18, 255, 161, 0, 255);
        }

        if $muted {
            rl-draw-text('[MUTE]', 512, BOARD_SIZE + 11, 18, 230, 41, 55, 255);
        } else {
            rl-draw-text('[SND]', 512, BOARD_SIZE + 11, 18, 200, 200, 200, 255);
        }
    }

    method !draw-overlay(Int $state, Int $score, Int $high-score) {
        rl-draw-rect(0, 0, BOARD_SIZE, BOARD_SIZE, 0, 0, 0, 165);

        if $state == STATE_PAUSED {
            my Str $title = 'PAUSED';
            rl-draw-text($title, (BOARD_SIZE - rl-measure-text($title, 38)) div 2, BOARD_SIZE div 2 - 50, 38, 245, 245, 245, 255);
            my Str $sub1 = '[ENTER / P / SPACE] Resume';
            rl-draw-text($sub1, (BOARD_SIZE - rl-measure-text($sub1, 20)) div 2, BOARD_SIZE div 2 + 10, 20, 200, 200, 200, 255);
            my Str $sub2 = '[M] Main Menu';
            rl-draw-text($sub2, (BOARD_SIZE - rl-measure-text($sub2, 20)) div 2, BOARD_SIZE div 2 + 42, 20, 130, 130, 130, 255);
            return;
        }

        my Bool $is-win = $state == STATE_VICTORY;
        my Str $end-title = $is-win ?? 'YOU WIN!' !! 'GAME OVER';
        if $is-win {
            rl-draw-text($end-title, (BOARD_SIZE - rl-measure-text($end-title, 40)) div 2, BOARD_SIZE div 2 - 65, 40, 255, 203, 0, 255);
        } else {
            rl-draw-text($end-title, (BOARD_SIZE - rl-measure-text($end-title, 40)) div 2, BOARD_SIZE div 2 - 65, 40, 230, 41, 55, 255);
        }

        my Str $sc-text = "SCORE: $score   |   BEST: $high-score";
        rl-draw-text($sc-text, (BOARD_SIZE - rl-measure-text($sc-text, 22)) div 2, BOARD_SIZE div 2 - 10, 22, 245, 245, 245, 255);

        my Str $p1 = '[ENTER] Play Again';
        rl-draw-text($p1, (BOARD_SIZE - rl-measure-text($p1, 20)) div 2, BOARD_SIZE div 2 + 35, 20, 0, 228, 48, 255);
        my Str $p2 = '[M / ESC] Main Menu';
        rl-draw-text($p2, (BOARD_SIZE - rl-measure-text($p2, 20)) div 2, BOARD_SIZE div 2 + 68, 20, 200, 200, 200, 255);
    }
}
