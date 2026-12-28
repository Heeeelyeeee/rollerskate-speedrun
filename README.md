# Rollerskate Speedrun

A small first-person rollerskating game made with Godot 4.7 and GDScript. You skate a short course against the clock: jump the gap, grind the rail, ride the wall and cross the finish line.

![Jumping the gap towards the first checkpoint](docs/checkpoint.png)

![On the landing strip, with the wall ride ahead](docs/wall.png)

## Run it

1. Install [Godot 4.7](https://godotengine.org/download) (standard version, no .NET needed).
2. In the project manager, choose **Import** and pick `project.godot`.
3. Press **F5**.

There is one course. Best time, checkpoint splits and best score are saved on your machine.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD | Left stick |
| Look | Mouse | Not supported |
| Jump, double jump, wall jump | Space | A |
| Drift, or hold beside a wall to ride it | Shift | B |
| Handbrake | Ctrl | Back |
| Respawn at checkpoint | Backspace | X |
| Restart | R | Y |
| Pause | Esc | |

Skate onto a rail at speed to grind it. Drifts, grinds, wall rides and air time score points, and chaining them raises the multiplier up to x8.

## How it works

- **Movement** is a state machine with five states: Ground, Air, Drift, Grind and WallRide. Each one is a script in `scripts/player/skater_states/`. Shared physics is in `scripts/player/skater.gd`.
- **Tuning** values (speeds, gravity, jump height, thresholds) are in one resource, `resources/`, so the feel can be changed without touching code.
- **Forgiving input**: a jump pressed just before landing still counts, and rails and walls you just left can't catch you again for a moment.
- **Run timer and scoring** are two autoloads, `SpeedrunManager` and `ComboManager`. The HUD listens to their signals.
- **No asset files**: sounds are generated in code when the game loads, and the skater and ramps are built from code. The look comes from toon, outline and sky shaders in `shaders/`.

## Test scenes

`scenes/test/` has a scene per mechanic that plays scripted input and prints each state change:

```
godot --headless --quit-after 600 res://scenes/test/test_grind.tscn
```

Without `--headless`, add `-- --screenshot=grind.png` to save a picture at the end. These are for checking by eye. They don't pass or fail on their own.

## Known limits

- One short course.
- The finish line counts even if you miss a checkpoint.
- No camera control on a gamepad.

Built with AI coding tools.
