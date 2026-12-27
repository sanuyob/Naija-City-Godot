# Lagos City — Godot 4.8 runtime integration patch

This patch adds the runtime environment rig and a visibility controller for the interior groups created in the Lagos 3D scene.

## Scene work completed in the source 3D scene

- Seven tower/low-rise mesh intersections were resolved while retaining the street-block arrangement.
- 30 interiors were built inside their host building footprints: 22 low-rise buildings and 8 towers.
- Each interior is parented beneath `INT_ROOT_<host>`; each root has an `INT_ENTRY_<host>` child at the street-facing negative-Y frontage.
- The 8 towers have twin elevator shafts, per-floor landing doors, a protected stair and service riser.

Use the updated 3D Jutsu scene and export the revised GLB before importing it into the editable Godot project.

## Add to the Godot project

1. Copy this `godot_runtime` folder into the root of the editable Godot project.
2. Instance `res://godot_runtime/LagosEnvironmentRig.tscn` once in the main world scene.
3. Add a `LagosInteriorVisibilityController` node to the world scene and attach `LagosInteriorVisibilityController.gd`.
4. Set `player_path` to the player CharacterBody3D/Node3D and `imported_city_root_path` to the root node of the imported Lagos GLB.
5. Ensure the imported GLB retains node names such as `INT_ROOT_BLD_Block`, `INT_ENTRY_BLD_Block`, and `BLD_Block`. The manager discovers roots by name.
6. Adjust `enter_distance` and `exit_distance` after testing the actual door collider and player scale.

The manager switches the visible interior group and hides the single host shell mesh while that interior is active. It does not create the building's door aperture or edit the existing collision/navigation setup; those must match the actual player controller and imported building collision scene.

## Day/night and rendering behaviour

The controller cycles a full 24-hour day in `full_day_seconds`, or call `set_time_of_day(hour)` for scripted transitions. It blends the sky, sun, moon, ambient light, haze, exposure, contrast and saturation. AgX is used for highlight roll-off. The default cross-renderer depth fog remains active as an aerial-haze fallback.

The controller checks Godot's actual rendering method at runtime:
- **Forward+**: depth haze + volumetric fog + SSAO + SSR.
- **Compatibility** (the web renderer): depth haze + SSAO; reflection probes and sky reflections are the reflection fallback.
- **Mobile** (normal Android target): depth haze + sky/reflection probes; built-in SSAO, SSR and volumetric fog are disabled because this renderer does not support those effects.

This matters for Android: Godot 4.8 lists volumetric fog and screen-space reflections as Forward+-only; SSAO works on Forward+ and Compatibility but not Mobile. Forward+ on mobile is supported but documented as poorly optimized, so the runtime script does not force it. The browser deployment uses Compatibility, where volumetric fog and SSR are not available.

For reflections, add one `ReflectionProbe` per important interior room (or larger room zone), set its size to the room bounds, enable box projection, and leave `update_mode` on `UPDATE_ONCE`. The environment controller provides `create_room_reflection_probe()` to create these from an interior root. Do not set every probe to update every frame.

## Important verification status

The existing GitHub Pages branch contains a compiled Godot web export (`index.html`, `index.js`, `index.wasm`, PCK) rather than the editable Godot source project (`project.godot`, original `.tscn` scenes and game `.gd` scripts). These files are therefore a ready-to-copy Godot 4.8 integration patch on a separate feature branch, not a modification of the live compiled deployment. The controller should be run in the editable project and profiled on the target Android device before enabling any high-cost profile.
