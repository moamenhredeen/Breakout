const rl = @import("raylib");
const std = @import("std");

const screen_width = 800;
const screen_height = 600;

const brick_rows = 5;
const brick_cols = 10;
const brick_w = 70;
const brick_h = 20;
const brick_pad = 5;
const bricks_offset_x = (screen_width - (brick_cols * (brick_w + brick_pad) - brick_pad)) / 2;
const bricks_offset_y = 60;

const paddle_w = 100;
const paddle_h = 14;
const paddle_y = screen_height - 40;
const paddle_speed = 8;

const ball_radius = 8;
const initial_ball_speed = 5;

const brick_colors = [_]rl.Color{ .red, .orange, .yellow, .green, .sky_blue };

const Ball = struct {
    x: f32,
    y: f32,
    vx: f32,
    vy: f32,
};

const GameState = enum { playing, won, lost };

var bricks: [brick_rows][brick_cols]bool = undefined;
var paddle_x: f32 = undefined;
var ball: Ball = undefined;
var score: u32 = 0;
var lives: u32 = 3;
var state: GameState = .playing;

fn resetBall() void {
    ball = .{
        .x = screen_width / 2,
        .y = paddle_y - ball_radius - 2,
        .vx = initial_ball_speed,
        .vy = -initial_ball_speed,
    };
}

fn initGame() void {
    for (0..brick_rows) |r| {
        for (0..brick_cols) |c| {
            bricks[r][c] = true;
        }
    }
    paddle_x = (screen_width - paddle_w) / 2;
    score = 0;
    lives = 3;
    state = .playing;
    resetBall();
}

fn brickRect(row: usize, col: usize) rl.Rectangle {
    return .{
        .x = @as(f32, @floatFromInt(bricks_offset_x + col * (brick_w + brick_pad))),
        .y = @as(f32, @floatFromInt(bricks_offset_y + row * (brick_h + brick_pad))),
        .width = brick_w,
        .height = brick_h,
    };
}

fn update() void {
    if (state != .playing) {
        if (rl.isKeyPressed(.space)) initGame();
        return;
    }

    // Move paddle
    if (rl.isKeyDown(.left) or rl.isKeyDown(.a)) paddle_x -= paddle_speed;
    if (rl.isKeyDown(.right) or rl.isKeyDown(.d)) paddle_x += paddle_speed;
    paddle_x = std.math.clamp(paddle_x, 0, screen_width - paddle_w);

    // Move ball
    ball.x += ball.vx;
    ball.y += ball.vy;

    // Wall collisions
    if (ball.x - ball_radius <= 0 or ball.x + ball_radius >= screen_width) ball.vx = -ball.vx;
    if (ball.y - ball_radius <= 0) ball.vy = -ball.vy;

    // Fell off bottom
    if (ball.y > screen_height + ball_radius) {
        lives -= 1;
        if (lives == 0) {
            state = .lost;
        } else {
            resetBall();
        }
        return;
    }

    // Paddle collision
    const paddle_rect = rl.Rectangle{
        .x = paddle_x,
        .y = paddle_y,
        .width = paddle_w,
        .height = paddle_h,
    };
    if (ball.vy > 0 and rl.checkCollisionCircleRec(.{ .x = ball.x, .y = ball.y }, ball_radius, paddle_rect)) {
        ball.vy = -@abs(ball.vy);
        // Angle based on where ball hits paddle
        const hit = (ball.x - paddle_x) / paddle_w; // 0..1
        ball.vx = (hit - 0.5) * 2.0 * initial_ball_speed;
    }

    // Brick collisions
    var any_alive = false;
    for (0..brick_rows) |r| {
        for (0..brick_cols) |c| {
            if (!bricks[r][c]) continue;
            any_alive = true;
            const br = brickRect(r, c);
            if (rl.checkCollisionCircleRec(.{ .x = ball.x, .y = ball.y }, ball_radius, br)) {
                bricks[r][c] = false;
                score += 10;
                ball.vy = -ball.vy;
            }
        }
    }
    if (!any_alive) state = .won;
}

fn draw() void {
    rl.beginDrawing();
    defer rl.endDrawing();
    rl.clearBackground(.{ .r = 20, .g = 20, .b = 30, .a = 255 });

    // Bricks
    for (0..brick_rows) |r| {
        for (0..brick_cols) |c| {
            if (!bricks[r][c]) continue;
            const br = brickRect(r, c);
            rl.drawRectangleRec(br, brick_colors[r]);
        }
    }

    // Paddle
    rl.drawRectangleRec(.{
        .x = paddle_x,
        .y = paddle_y,
        .width = paddle_w,
        .height = paddle_h,
    }, .white);

    // Ball
    rl.drawCircle(
        @intFromFloat(ball.x),
        @intFromFloat(ball.y),
        ball_radius,
        .white,
    );

    // HUD
    var score_buf: [32:0]u8 = std.mem.zeroes([32:0]u8);
    _ = std.fmt.bufPrint(&score_buf, "Score: {d}", .{score}) catch {};
    rl.drawText(&score_buf, 10, 10, 20, .white);

    var lives_buf: [32:0]u8 = std.mem.zeroes([32:0]u8);
    _ = std.fmt.bufPrint(&lives_buf, "Lives: {d}", .{lives}) catch {};
    rl.drawText(&lives_buf, screen_width - 100, 10, 20, .white);

    // Game over / win
    if (state == .won) {
        rl.drawText("YOU WIN! Press SPACE to restart", 200, screen_height / 2, 24, .green);
    } else if (state == .lost) {
        rl.drawText("GAME OVER! Press SPACE to restart", 180, screen_height / 2, 24, .red);
    }
}

pub fn main() anyerror!void {
    rl.initWindow(screen_width, screen_height, "Breakout!");
    defer rl.closeWindow();
    rl.setTargetFPS(60);

    initGame();

    while (!rl.windowShouldClose()) {
        update();
        draw();
    }
}
