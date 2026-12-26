unit module Snake::Storage;
use Snake::Config;
use Snake::Bridge;

sub score-path(Int $mode --> IO::Path) {
    my $dir = $*PROGRAM.parent;
    my $fname = $mode == MODE_WRAP ?? 'highscore.txt' !! 'highscore_walls.txt';
    return $dir.add($fname);
}

sub load-high-score(Int $mode --> Int) is export {
    my $p = score-path($mode);
    return 0 unless $p.e;
    my $raw = $p.slurp.trim;
    return 0 unless $raw ~~ /^\d+$/;
    my Int $val = +$raw;
    return $val >= 0 ?? $val !! 0;
    CATCH { default { return 0 } }
}

sub save-high-score(Int $mode, Int $score) is export {
    return if $score < 0;
    score-path($mode).spurt(~$score);
    CATCH { default { } }
}
