# IRAN WAR — Unity migration

This folder starts the Unity migration while the original Godot project remains intact at the repository root.

## Target
- Unity 2022.3 LTS
- Android / ARM64
- Mobile-first performance target: 60 FPS where device capability allows

## Current prototype
The first runtime scaffold generates a simple training arena, cover blocks, directional lighting, and a first-person player at runtime. Keyboard movement is available in the Editor; touch-drag on the right side of the screen controls looking on Android.

## Next milestones
1. Add an on-screen movement joystick and action buttons.
2. Add weapon handling and target practice.
3. Replace generated geometry with optimized environment assets.
4. Add LAN multiplayer after the single-player loop is stable.
5. Configure Android build automation after Unity license activation is available.

The Unity Editor is required to open, inspect, and validate the project. GitHub Actions Android builds require a valid Unity license activation setup.
