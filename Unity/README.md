# IRAN WAR — Drone & Missile Prototype

The Unity migration lives in this folder. The original Godot files remain at the repository root for now.

## Gameplay direction
A fictional remote-drone combat game focused on piloting, base defense and arcade-style objectives — not a soldier or gun-shooter game.

## Current prototype scaffold
- Procedurally generated island, simple buildings and a base.
- Three selectable drone profiles: Scout, Ranger and Heavy.
- Touch flight controls and keyboard controls in the Unity Editor.
- Five practice targets with mission tracking.
- HUD shows score and remaining targets; each target gives 100 points.
- Game missiles collide with practice targets.
- Mission-complete message appears when all practice targets are cleared.

## Planned next steps
1. Add visible target markers and mission guidance.
2. Add buildable base structures and defenses.
3. Add teams and LAN multiplayer (target: up to 10 players).
4. Improve visuals and optimize for Android.
5. Open and validate the project in Unity Editor, then prepare Android build automation.

Unity Editor is required to open and validate the project. Android builds through GitHub Actions require valid Unity license activation.
