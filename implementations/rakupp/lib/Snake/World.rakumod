unit module Snake::World;
use Snake::Config;
use Snake::Bridge;

sub is-opposite(Int $a, Int $b --> Bool) {
    return ($a == DIR_LEFT && $b == DIR_RIGHT) ||
           ($a == DIR_RIGHT && $b == DIR_LEFT) ||
           ($a == DIR_UP && $b == DIR_DOWN) ||
           ($a == DIR_DOWN && $b == DIR_UP);
}

class SnakeWorld is export {
    has Int $.mode is rw = MODE_WRAP;
    has SnakeSegment $.head is rw;
    has @.tail;
    has FoodPoint $.fruit is rw;
    has FoodPoint $.bonus-fruit is rw;
    has Bool $.bonus-active is rw = False;
    has Num $.bonus-timer is rw = 0e0;
    has Num $!bonus-spawn-timer = 0e0;

    has Int $.dir is rw = DIR_STOP;
    has @!input-queue;

    has Int $.score is rw = 0;
    has Bool $.game-over is rw = False;
    has Bool $.victory is rw = False;
    has Num $!move-timer = 0e0;
    has Num $.shake-timer is rw = 0e0;
    has Num $.elapsed-time is rw = 0e0;

    has @.particles;
    has @.popups;

    submethod TWEAK() {
        self.reset(MODE_WRAP);
    }

    method reset(Int $mode) {
        $!mode = $mode;
        $!game-over = False;
        $!victory = False;
        $!dir = DIR_STOP;
        @!input-queue = ();
        $!score = 0;
        $!move-timer = 0e0;
        $!shake-timer = 0e0;
        $!elapsed-time = 0e0;

        my $hx = CELL_COUNT div 2;
        my $hy = CELL_COUNT div 2;
        $!head = SnakeSegment.new(x => $hx, y => $hy, dir => DIR_STOP);
        @!tail = (SnakeSegment.new(x => $hx, y => $hy + 1, dir => DIR_UP),);

        $!bonus-active = False;
        $!bonus-timer = 0e0;
        $!bonus-spawn-timer = Num(rl-get-random(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC));

        @!particles = ();
        @!popups = ();

        my $spawned = self!spawn-on-free-cell(False);
        if $spawned.defined {
            $!fruit = $spawned;
        } else {
            $!victory = True;
        }
    }

    method queue-direction(Int $next) {
        return if $next == DIR_STOP || $!game-over || $!victory;
        return if @!input-queue.elems >= 2;

        my Int $ref-dir = @!input-queue.elems > 0 ?? @!input-queue[*-1] !! $!dir;
        # Tail starts directly below head at (head.x, head.y + 1), so disallow DOWN on first move.
        return if $ref-dir == DIR_STOP && $next == DIR_DOWN;
        return if $next == $ref-dir || is-opposite($next, $ref-dir);

        @!input-queue.push($next);
    }

    method move-interval(--> Num) {
        my Num $val = BASE_MOVE_INTERVAL - $!score * SPEED_STEP_PER_POINT;
        return $val < MIN_MOVE_INTERVAL ?? MIN_MOVE_INTERVAL !! $val;
    }

    method speed-percent(--> Num) {
        my Num $t = 1e0 - (self.move-interval - MIN_MOVE_INTERVAL) / (BASE_MOVE_INTERVAL - MIN_MOVE_INTERVAL);
        $t = 0e0 if $t < 0e0;
        $t = 1e0 if $t > 1e0;
        return $t * 100e0;
    }

    method !spawn-on-free-cell(Bool $exclude-fruit) {
        my @free;
        for ^CELL_COUNT -> $y {
            for ^CELL_COUNT -> $x {
                next if $!head.x == $x && $!head.y == $y;
                next if $exclude-fruit && $!fruit.x == $x && $!fruit.y == $y;

                my Bool $occupied = False;
                for @!tail -> $seg {
                    if $seg.x == $x && $seg.y == $y {
                        $occupied = True;
                        last;
                    }
                }
                @free.push(FoodPoint.new(x => $x, y => $y)) unless $occupied;
            }
        }
        return Nil if @free.elems == 0;
        my Int $idx = rl-get-random(0, @free.elems - 1);
        return @free[$idx];
    }

    method !spawn-burst(Int $cell-x, Int $cell-y, Int $r, Int $g, Int $b, Int $count) {
        my Num $cx = ($cell-x + 0.5e0) * CELL_SIZE;
        my Num $cy = ($cell-y + 0.5e0) * CELL_SIZE;
        for ^$count {
            my Num $ang = rl-get-random(0, 6283) / 1000e0;
            my Num $spd = Num(rl-get-random(45, 145));
            my Num $life = rl-get-random(28, 52) / 100e0;
            my Num $rad = rl-get-random(22, 45) / 10e0;
            @!particles.push(Particle.new(
                x => $cx, y => $cy,
                vx => cos($ang) * $spd,
                vy => sin($ang) * $spd,
                life => $life, max-life => $life,
                radius => $rad,
                r => $r, g => $g, b => $b
            ));
        }
    }

    method !spawn-popup(Int $cell-x, Int $cell-y, Int $points, Bool $is-bonus) {
        @!popups.push(FloatingText.new(
            x => ($cell-x + 0.5e0) * CELL_SIZE,
            y => Num($cell-y * CELL_SIZE),
            life => 0.75e0, max-life => 0.75e0,
            points => $points,
            is-bonus => $is-bonus
        ));
    }

    method update(Num $dt, StepEvents $events) {
        $events.ate-fruit = False;
        $events.ate-bonus = False;
        $events.crashed = False;
        $events.won = False;
        $!elapsed-time += $dt;

        if $!shake-timer > 0e0 {
            $!shake-timer -= $dt;
            $!shake-timer = 0e0 if $!shake-timer < 0e0;
        }

        if @!particles.elems > 0 {
            my @alive-p;
            for @!particles -> $p {
                $p.x += $p.vx * $dt;
                $p.y += $p.vy * $dt;
                $p.vx *= 0.94e0;
                $p.vy *= 0.94e0;
                $p.life -= $dt;
                @alive-p.push($p) if $p.life > 0e0;
            }
            @!particles = @alive-p;
        }

        if @!popups.elems > 0 {
            my @alive-f;
            for @!popups -> $ft {
                $ft.y -= 28e0 * $dt;
                $ft.life -= $dt;
                @alive-f.push($ft) if $ft.life > 0e0;
            }
            @!popups = @alive-f;
        }

        return if $!game-over || $!victory;
        return if $!dir == DIR_STOP && @!input-queue.elems == 0;

        if $!dir != DIR_STOP {
            if !$!bonus-active {
                $!bonus-spawn-timer -= $dt;
                if $!bonus-spawn-timer <= 0e0 {
                    my $bf = self!spawn-on-free-cell(True);
                    if $bf.defined {
                        $!bonus-fruit = $bf;
                        $!bonus-active = True;
                        $!bonus-timer = BONUS_LIFETIME_SEC;
                    } else {
                        $!bonus-spawn-timer = Num(rl-get-random(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC));
                    }
                }
            } else {
                $!bonus-timer -= $dt;
                if $!bonus-timer <= 0e0 {
                    $!bonus-active = False;
                    $!bonus-spawn-timer = Num(rl-get-random(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC));
                }
            }
        }

        $!move-timer += $dt;
        return if $!dir != DIR_STOP && $!move-timer < self.move-interval;
        $!move-timer = 0e0;

        if @!input-queue.elems > 0 {
            $!dir = @!input-queue.shift;
        }
        return if $!dir == DIR_STOP;

        my Int $next-x = $!head.x;
        my Int $next-y = $!head.y;
        if    $!dir == DIR_LEFT  { $next-x-- }
        elsif $!dir == DIR_RIGHT { $next-x++ }
        elsif $!dir == DIR_UP    { $next-y-- }
        elsif $!dir == DIR_DOWN  { $next-y++ }

        if $!mode == MODE_WRAP {
            if    $next-x < 0            { $next-x = CELL_COUNT - 1 }
            elsif $next-x >= CELL_COUNT  { $next-x = 0 }
            if    $next-y < 0            { $next-y = CELL_COUNT - 1 }
            elsif $next-y >= CELL_COUNT  { $next-y = 0 }
        } else {
            if $next-x < 0 || $next-x >= CELL_COUNT || $next-y < 0 || $next-y >= CELL_COUNT {
                $!game-over = True;
                $!shake-timer = 0.28e0;
                $events.crashed = True;
                self!spawn-burst($!head.x, $!head.y, 235, 70, 70, 18);
                return;
            }
        }

        my Bool $ate-fruit = ($next-x == $!fruit.x && $next-y == $!fruit.y);
        my Bool $ate-bonus = ($!bonus-active && $next-x == $!bonus-fruit.x && $next-y == $!bonus-fruit.y);
        my Bool $growing = $ate-fruit || $ate-bonus;

        $!head.dir = $!dir;
        my $prev-tail-end = @!tail.elems > 0
            ?? SnakeSegment.new(x => @!tail[*-1].x, y => @!tail[*-1].y, dir => @!tail[*-1].dir)
            !! SnakeSegment.new(x => $!head.x, y => $!head.y, dir => $!head.dir);

        my $carry = SnakeSegment.new(x => $!head.x, y => $!head.y, dir => $!head.dir);
        for ^@!tail.elems -> $i {
            my $tmp = @!tail[$i];
            @!tail[$i] = $carry;
            $carry = $tmp;
        }
        if $growing {
            @!tail.push($prev-tail-end);
        }

        $!head.x = $next-x;
        $!head.y = $next-y;

        for @!tail -> $seg {
            if $seg.x == $!head.x && $seg.y == $!head.y {
                $!game-over = True;
                $!shake-timer = 0.28e0;
                $events.crashed = True;
                self!spawn-burst($!head.x, $!head.y, 235, 70, 70, 18);
                return;
            }
        }

        if $ate-fruit {
            $!score += REGULAR_FRUIT_POINTS;
            $events.ate-fruit = True;
            self!spawn-burst($!fruit.x, $!fruit.y, 230, 55, 65, 14);
            self!spawn-popup($!fruit.x, $!fruit.y, REGULAR_FRUIT_POINTS, False);
            my $next-fruit = self!spawn-on-free-cell($!bonus-active);
            if $next-fruit.defined {
                $!fruit = $next-fruit;
            } else {
                $!victory = True;
                $events.won = True;
                return;
            }
        }

        if $ate-bonus {
            $!score += BONUS_FRUIT_POINTS;
            $events.ate-bonus = True;
            $!bonus-active = False;
            $!bonus-spawn-timer = Num(rl-get-random(BONUS_MIN_DELAY_SEC, BONUS_MAX_DELAY_SEC));
            self!spawn-burst($!bonus-fruit.x, $!bonus-fruit.y, 255, 210, 60, 22);
            self!spawn-popup($!bonus-fruit.x, $!bonus-fruit.y, BONUS_FRUIT_POINTS, True);
        }
    }
}
