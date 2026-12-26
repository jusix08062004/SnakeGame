const rl = @import("raylib.zig");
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
        rl.SetConfigFlags(rl.FLAG_VSYNC_HINT | rl.FLAG_WINDOW_RESIZABLE);
        rl.InitWindow(t.GAME_WIDTH, t.GAME_HEIGHT, "Zig Snake Game");
        rl.SetTargetFPS(60);
        rl.SetExitKey(rl.KEY_NULL);

        const icon = rl.LoadImageFromMemory(".png", ICON_PNG_DATA.ptr, @intCast(ICON_PNG_DATA.len));
        rl.SetWindowIcon(icon);
        rl.UnloadImage(icon);

        var game = SnakeGame{
            .state = .menu,
            .selected_mode = .wrap,
            .high_score = storage.loadHighScore(.wrap),
            .exit_requested = false,
            .audio = aud.AudioManager.init(),
            .renderer = rend.Renderer.init(),
            .world = w.SnakeWorld.init(),
        };
        game.world.reset(game.selected_mode);
        return game;
    }

    pub fn deinit(self: *SnakeGame) void {
        self.renderer.deinit();
        self.audio.deinit();
        rl.CloseWindow();
    }

    fn startNewRun(self: *SnakeGame) void {
        self.high_score = storage.loadHighScore(self.selected_mode);
        self.world.reset(self.selected_mode);
        self.audio.startMusic();
        self.state = .playing;
    }

    pub fn handleEvents(self: *SnakeGame) void {
        if (rl.IsKeyPressed(rl.KEY_F11)) rl.ToggleBorderlessWindowed();
        if (rl.IsKeyPressed(rl.KEY_V)) self.audio.toggleMute();

        if (self.state == .menu) {
            if (rl.IsKeyPressed(rl.KEY_TAB)) {
                self.selected_mode = if (self.selected_mode == .wrap) .walls else .wrap;
                self.high_score = storage.loadHighScore(self.selected_mode);
            }
            if (rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE)) {
                self.startNewRun();
            }
            if (rl.IsKeyPressed(rl.KEY_ESCAPE)) {
                self.exit_requested = true;
            }
        } else if (self.state == .playing) {
            if (rl.IsKeyPressed(rl.KEY_ESCAPE) or rl.IsKeyPressed(rl.KEY_P)) {
                self.state = .paused;
                self.audio.pauseMusic();
                return;
            }
            if (rl.IsKeyPressed(rl.KEY_A) or rl.IsKeyPressed(rl.KEY_LEFT))  self.world.queueDirection(.left);
            if (rl.IsKeyPressed(rl.KEY_D) or rl.IsKeyPressed(rl.KEY_RIGHT)) self.world.queueDirection(.right);
            if (rl.IsKeyPressed(rl.KEY_W) or rl.IsKeyPressed(rl.KEY_UP))    self.world.queueDirection(.up);
            if (rl.IsKeyPressed(rl.KEY_S) or rl.IsKeyPressed(rl.KEY_DOWN))  self.world.queueDirection(.down);
        } else if (self.state == .paused) {
            if (rl.IsKeyPressed(rl.KEY_ESCAPE) or rl.IsKeyPressed(rl.KEY_P) or
                rl.IsKeyPressed(rl.KEY_ENTER) or rl.IsKeyPressed(rl.KEY_SPACE))
            {
                self.state = .playing;
                self.audio.resumeMusic();
            } else if (rl.IsKeyPressed(rl.KEY_M)) {
                self.audio.stopMusic();
                self.state = .menu;
            }
        } else if (self.state == .gameover_screen or self.state == .victory_screen) {
            if (rl.IsKeyPressed(rl.KEY_ENTER)) {
                self.startNewRun();
            } else if (rl.IsKeyPressed(rl.KEY_M) or rl.IsKeyPressed(rl.KEY_ESCAPE)) {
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
        return self.exit_requested or rl.WindowShouldClose();
    }
};

pub fn main() void {
    var game = SnakeGame.init();
    defer game.deinit();

    while (!game.shouldClose()) {
        game.handleEvents();
        game.update(rl.GetFrameTime());
        game.draw();
    }
}
