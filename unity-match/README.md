# Unity match-engine migration — stage 1 (not yet integrated)

This is a separate Unity 6 project, intentionally excluded from the Godot importer using .gdignore. The existing Snooker Career APK still uses the verified Godot match implementation. Do not describe the practice build as the full career game.

## Implemented source
- C# fixed-step planar shot solver porting the existing table geometry, drag, collision impulse, spin transfer, side-spin cushion response and pocket detection.
- Unity-generated 3D table, balls, cue, lighting, overhead and behind-the-cue camera.
- Touch aim, fine aim, separated strike, two-axis cue tip selection and three outlined shot guides.
- Versioned JSON stroke request/result objects; stable ball array indices, match and stroke IDs, first contact, potted indices, settled ball positions.
- Editor regression checks and a manual Android prototype workflow.

## Build
Unity 6000.0.85f2 with Android Build Support, SDK/NDK and OpenJDK. In Unity open this directory and choose Snooker Career > Create Unity practice scene to preview. CI requires valid Unity activation secrets (see https://game.ci/docs/github/activation/). Run the Build Unity match prototype workflow after configuring them. The practice package has a distinct application ID and cannot overwrite the career APK. Neither the Unity editor nor the Android prototype has been verified here.

## Integration boundary (not implemented)
The production replacement requires porting the full match controller and referee behavior (including free balls, misses, respots, Shoot Out and concessions), opponent shot planning and instant result statistics, and the checkpoint exchange. A native Android host must embed Unity's exported unityLibrary module, launch its full-screen activity, and return a validated result/checkpoint to the existing Godot career process. Do not accept a replayed stroke ID, duplicated completion or incompatible snapshot. No career money, ranking or history mutations should occur in the practice module. Preserve Godot as authoritative for career progression. Until these steps pass parity tests and an integrated Android build is verified, keep the production match entry unchanged.

Unity as a Library: https://docs.unity3d.com/6000.0/Documentation/Manual/UnityasaLibrary-Android.html
