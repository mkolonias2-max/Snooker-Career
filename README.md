# Snooker Career

First Android prototype: planar table physics with a separate 3D Godot presentation. All 22 balls have actual positions and velocities; the renderer never decides a pot or match result.

Select one of six archetypes for each player, choose best of 3/5/7/9, and press Play or Next shot. Safety overrides the human-side AI for one shot. Camera switches between overhead and angled views. Playback speed scales physics time without changing the fixed integration step.

Includes collisions, cloth drag, cushion rebound, pockets, simplified follow/draw, geometric pot selection, basic safety and escape candidates, red/colour scoring, foul points, respotting, colours and frame/match scoring. Not a complete referee or calibrated professional physics engine: spin, multi-shot planning, snooker/miss/free-ball rules, cue-in-hand, rest and pace modelling and AI safety need further work. Career, agents, rankings, training and saves are planned, not implemented in the first match-lab build.

Godot 4.4.1, Compatibility renderer. Open project.godot in Godot to run on desktop. Android APK build is via Actions, using a debug signing key.
