# Verification report — 0.1.0

Tested with Godot 4.8.stable.official.6b1d9928d on Linux, 2026-12-23.

| Check | Result |
|---|---|
| Import all scripts and main scene with Godot editor headless | PASS — no script errors |
| Run main scene for 120 iterations with Godot headless | PASS — no runtime errors |
| Profile, combat and instantiated UI tests | PASS — 52 checks, 0 failures |
| JSON persistence / corrupted save rejection | PASS |
| Multi-touch dispatch with independent synthetic touch IDs | PASS — simulated |
| Workflow YAML parsing | PASS — syntax only |
| APK export and verification using Android SDK | NOT RUN |
| GitHub Actions workflows on hosted runners | NOT RUN |
| Visual screenshot/device testing and Android hardware performance | NOT RUN |

The full test program is in `tests/test_suite.gd`; its recorded local output is in `docs/test-output.txt`. The UI test instantiates the actual main scene and invokes UI flow and synthetic input, but headless rendering cannot establish appearance or real hardware touch behavior.

## Test coverage

Profile creation, insufficient funds, unlock gating, buying/equipping weapons and armor, skill mastery, XP levels, one-time contract rewards, monotonic wave unlock, JSON save/load including overwrite and malformed JSON, basic strike range/cooldown, pulse energy, dash and boundary, AI warning and damage, wave progression, boss reward, defeat and retry, landscape logical viewport, all four menu types, keyboard shortcuts and independent touch IDs.

## Reproduction

```sh
godot --headless --editor --path . --quit
godot --headless --path . --quit-after 120
godot --headless --path . --script res://tests/test_suite.gd
```

Before shipping, run the manual Android debug APK workflow and exercise it on a target phone. A passing headless test suite is evidence of functioning source logic, not proof of a complete or release-ready Android game.
