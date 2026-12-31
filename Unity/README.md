# IRAN WAR — Mobile Combat Prototype

A Unity mobile prototype inspired by the broad vehicle/operator gameplay loop of Roblox Ballistic Warfare. All geometry and effects in this project are original; no Roblox assets or code are used.

## Implemented prototype loop
1. A bounded combat map loads with a generated terrain mesh and fixed industrial structures.
2. The launcher vehicle appears at its marked spawn pad.
3. The player enters the driver seat and drives using on-screen touch controls or keyboard input.
4. The player switches to the separate operator station.
5. The operator selects one of five fictional map sectors and launches an arcade projectile.
6. The projectile creates a lightweight particle impact effect.

## Visual and mobile improvements
- Generated terrain mesh with subtle height variation and vertex color variation.
- Industrial map structures, roof details, facade panels, spawn-pad markings, and launcher tube geometry.
- Directional warm sunlight, soft shadows, ambient lighting, and distance fog.
- Mobile driver controls, seat switching, operator sector selection, and launch interface.
- Speed-responsive chase-camera field of view.
- Projectile trail, layered particle bursts, and a short-lived impact light.
- Target frame rate requested at 60 FPS with 2x anti-aliasing.

## Intentional scope and limitations
- The map is a compact fixed combat arena, not an open world.
- No base building, practice targets, score counter, or unrelated mission systems.
- Water rendering is not included because the current map has no water area.
- Full volumetric cloud raymarching and expensive per-pixel motion blur are intentionally omitted from this mobile-first prototype. They need a dedicated render pipeline and device profiling before they are safe to enable.
- Materials use Unity's built-in Standard shader; this is not a complete texture-baked AAA PBR asset pipeline.
- The terrain, launcher, buildings, and effects are procedural prototype visuals, not final production art assets.

## Controls
- Touch: use REV / FWD / LEFT / RIGHT while in Driver Seat.
- Keyboard fallback: W/S to move and A/D to steer.
- Operator: choose a sector and press LAUNCH.
- Use EXIT SEAT to leave the current station.

## Project
- Unity Editor: 2022.3.62f1
- Main source: `Assets/Scripts/`

## Verification status
The source changes have been committed to GitHub, but this environment does not have Unity Editor or a C# compiler. The project has therefore **not** been compiled or run in Play Mode here, and no verified Android APK is available yet. The existing repository workflow named `android-apk.yml` is a Godot 4.3 export workflow, not a Unity build workflow; it must not be treated as proof that this Unity project builds.
