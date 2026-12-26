const rl = @import("../lib/raylib-zig/raylib.zig");
const t = @import("types.zig");
const w = @import("world.zig");
const storage = @import("storage.zig");
const aud = @import("audio.zig");
const rend = @import("renderer.zig");

const ICON_PNG_DATA = @import("../assets.zig").snake_png;

const SnakeGame = struct {
    state: t.GameState = .menu,
    selected_mode: t.GameMode = .wrap,
    high_score: i32 = 0,
    exit_requested: bool = false,
    audio: aud.AudioManager,
    renderer: rend.Renderer,
    world: w.SnakeWorld,

    pub fn init() SnakeGame {
        rl.setConfigFlags(.{ .vsync_hint = true, .window_resizable = true });
        rl.initWindow(t.GAME_WIDTH, t.GAME_HEIGHT, "Zig Snake Game");
        rl.setTargetFPS(60);
        rl.setExitKey(.null);

        if (rl.loadImageFromMemory(".png", ICON_PNG_DATA)) |icon| {
            rl.setWindowIcon(icon);
            rl.unloadImage(icon);
        } else |_| {}

        var game = SnakeGame{
            .state = .menu,
            .selected_mode = .wrap,
            .high_score = storage.loadHighScore(.wrap),
            .exit_requested = false,
            .audio = aud.AudioManager.init(),
            .renderer = rend.Renderer.init(),
            .world = w.SnakeWorld.init(),
        };
        game.world.reset(.wrap);
        return game;
    }

    pub fn deinit(self: *SnakeGame) void {
        self.renderer.deinit();
        self.audio.deinit();
        rl.closeWindow();
    }

    fn startNewRun(self: *SnakeGame) void {
        self.high_score = storage.loadHighScore(self.selected_mode);
        self.world.reset(self.selected_mode);
        self.audio.startMusic();
        self.state = .playing;
    }

    pub fn handleEvents(self: *SnakeGame) void {
        if (rl.isKeyPressed(.f11)) rl.toggleBorderlessWindowed();
        if (rl.isKeyPressed(.v)) self.audio.toggleMute();

        if (self.state == .menu) {
            if (rl.isKeyPressed(.tab)) {
                self.selected_mode = if (self.selected_mode == .wrap) .walls else .wrap;
                self.high_score = storage.loadHighScore(self.selected_mode);
            }
            if (rl.isKeyPressed(.enter) or rl.isKeyPressed(.space)) {
                self.startNewRun();
            }
            if (rl.isKeyPressed(.escape)) {
                self.exit_requested = true;
            }
        } else if (self.state == .playing) {
            if (rl.isKeyPressed(.escape) or rl.isKeyPressed(.p)) {
                self.state = .paused;
                self.audio.pauseMusic();
                return;
            }
            if (rl.isKeyPressed(.a) or rl.isKeyPressed(.left))  self.world.queueDirection(.left);
            if (rl.isKeyPressed(.d) or rl.isKeyPressed(.right)) self.world.queueDirection(.right);
            if (rl.isKeyPressed(.w) or rl.isKeyPressed(.up))    self.world.queueDirection(.up);
            if (rl.isKeyPressed(.s) or rl.isKeyPressed(.down))  self.world.queueDirection(.down);
        } else if (self.state == .paused) {
            if (rl.isKeyPressed(.escape) or rl.isKeyPressed(.p) or
                rl.isKeyPressed(.enter) or rl.isKeyPressed(.space))
            {
                self.state = .playing;
                self.audio.resumeMusic();
            } else if (rl.isKeyPressed(.m)) {
                self.audio.stopMusic();
                self.state = .menu;
            }
        } else if (self.state == .gameover_screen or self.state == .victory_screen) {
            if (rl.isKeyPressed(.enter)) {
                self.startNewRun();
            } else if (rl.isKeyPressed(.m) or rl.isKeyPressed(.escape)) {
                self.audio.stopMusic();
                self.state = .menu;
            }
        }
    }

    pub fn update(self: *SnakeGame, dt: f32) void {
        self.audio.update();

        var events: t.StepEvents = .{};
        if (self.state == .menu) {
            self.world.update(dt, &events);
            return;
        }

        if (self.state != .playing) {
            if (self.state == .gameover_screen or self.state == .victory_screen) {
                self.world.update(dt, &events);
            }
            return;
        }

        self.world.update(dt, &events);

        if (events.ate_fruit or events.ate_bonus) {
            self.audio.playEat();
            if (self.world.score > self.high_score) {
                self.high_score = self.world.score;
                storage.saveHighScore(self.selected_mode, self.high_score);
            }
        }

        if (events.crashed) {
            self.audio.stopMusic();
            self.audio.playGameOver();
            if (self.world.score > self.high_score) {
                self.high_score = self.world.score;
                storage.saveHighScore(self.selected_mode, self.high_score);
            }
            self.state = .gameover_screen;
        } else if (events.won) {
            self.audio.stopMusic();
            if (self.world.score > self.high_score) {
                self.high_score = self.world.score;
                storage.saveHighScore(self.selected_mode, self.high_score);
            }
            self.state = .victory_screen;
        }
    }

    pub fn draw(self: *SnakeGame) void {
        self.renderer.draw(&self.world, self.state, self.selected_mode, self.high_score, self.audio.muted);
    }

    pub fn shouldClose(self: *const SnakeGame) bool {
        return self.exit_requested or rl.windowShouldClose();
    }
};

pub fn main() void {
    var game = SnakeGame.init();
    defer game.deinit();

    while (!game.shouldClose()) {
        game.handleEvents();
        game.update(rl.getFrameTime());
        game.draw();
    }
}
