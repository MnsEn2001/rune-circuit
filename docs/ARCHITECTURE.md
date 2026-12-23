# Architecture and extension guide

## Dependency flow

```text
catalog (immutable content)
       |
profile (persistent state and progression)
       |
combat_world (simulation) <--- main (UI and input)
       |                          |
 procedural rendering           touch_pad / minimap
       |
  headless tests
```

- `catalog.gd` is the source of truth for tuning: weapons, skills, gear, zones, enemies, contracts. Keep IDs stable for saved games.
- `profile.gd` owns gold, shards, weapon / charm / armor ownership and selection, XP, quest claims, and wave unlocks. It validates IDs and clamps numeric counters during load.
- `combat_world.gd` owns transient position, HP, energy, cooldown, attack telegraphs, active enemies, spawning and FX. Combat uses a fixed Godot physics update and world coordinates. Actor position is clamped to the arena. No network services or third-party assets are needed.
- `main.gd` constructs its UI, controls menu pause/resume, and wires profile saves with a short debounce. Touch buttons can cast using a second touch ID while the joystick holds the first.
- `touch_pad.gd` implements a directional input vector. `minimap.gd` renders normalized positions.

## Save format

Path: `user://rune_circuit_profile.json`. Version 1 JSON. Write to temporary file and rename it to the target. Stored: level, xp, gold, shards, weapon IDs, owned weapons and gear, equipped gear, ranks, kill/wave/boss counters, claimed contracts, region-specific unlocked wave, current region. No sensitive data. Invalid schema or malformed JSON is rejected; the game starts from a fresh in-memory profile if no valid file loads.

Offline saves are user-modifiable and are not a security boundary. In any future multiplayer version, the server must be authoritative for rewards, damage, purchases, quests and inventory; never trust local counters from the client.

## Add more content

1. Choose a globally unique original ID and independently authored data in the catalog.
2. If adding a weapon or skill, implement the behavior and draw the corresponding visual in combat_world.
3. Add the ID to order arrays so the UI lists it.
4. For new persistent fields, update serialize/load, schema version/migration, and tests.
5. Add tests for range, cooldown, resources, rewards, progression and save round-trip. Validate with Godot headless; then test presentation and touch interactions on a real device.

For production: separate renderer into scene nodes/sprite sheets; add audio, configurable control positions, touch dead zone, settings, Thai localization, stronger profile migrations, collision shapes/navmesh for obstacle-aware enemies, and automated build signing plus Android device QA. Current scenery is visual-only, not solid terrain.
