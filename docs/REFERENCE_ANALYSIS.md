# Reference investigation and clean-room scope

## File actually inspected

User-supplied archive: Skill Master_1.2.1.apks (119,192,450 bytes). User indicated this is a third-party game and selected an original implementation with similar high-level systems and different design.

Observed read-only archive structure:

- Split archive, containing base.apk (102,300,636 uncompressed bytes) and split_config.arm64_v8a.apk (46,851,161 uncompressed bytes).
- Unity engine: Unity data directory, Unity native library, and IL2CPP global metadata and native library. Manifest includes Unity version string 6000.6.2f1.
- ARM64-v8a split includes the game's native libraries.
- Generic metadata terms indicate possible categories for skills, equipment, weapons, waves, dungeon, quests, boss, inventory and shop. These are structural signals only, not verified user journeys or gameplay.
- Compiled IL2CPP is not editable Unity project source, and archive inspection cannot establish private backend code, server data, balance rules, or original gameplay in full.

No APK was installed or executed. No proprietary original assets, game code, levels, fonts, animation, text, UI, signing keys or endpoints are included in this source. No third-party source was decompiled for implementation.

## New independent design

| Genre-level category | New original implementation |
|---|---|
| Skill-based combat | Four authored rune skills with cooldowns, energy, distinct effects and upgrades |
| Weapon and gear progression | Three authored weapons, armor and charm; forge using local earned gold |
| Battles and dungeons | Three original procedural arenas with waves and escalating difficulty |
| Boss encounters | Original Obsidian Herald with distinct silhouette and ground-warning attack |
| Quests and rewards | Three original contracts, XP, gold and rune mastery shards |
| Mobile interaction | New landscape Godot HUD, radar, joystick + multi-touch buttons |
| Persistence | New offline JSON profile; no original service dependencies |

Observed metadata does not confirm the original's camera, input, market, or gameplay details. All specific mechanics, identifiers, names, layouts, images, enemy geometry and balance numbers in this codebase were independently authored. This is not a port, remaster or clone.
