---
name: distill-rule
description: >-
  Distills an FRC robot Failure description or telemetry field into a tuned
  Penguin Quality YAML/CEL Rule, Backtests it read-only against past Matches
  in the Google Drive season folder and local Library, and edits the Rules File
  in the robot-code Deploy Directory. Use when turning a match failure, fault,
  or wpilog signal into a Rule, tuning thresholds with Backtest, or when the
  user mentions "distill rule", "add a rule", "backtest a rule", or "/distill-rule".
---

# Distill Rule

Turn a Failure description (the usual case) or a telemetry field to watch into a tuned Penguin Quality Rule in the robot-code Deploy Directory.

## Hard Rules

- **Never write or rewrite Reports** (`prematch*.json`, `postmatch*.json`).
- **Never edit, split, or rewrite Log Files** (`.wpilog`, `.hoot`, `.log`).
- **Never copy or deploy files onto the robot** — edit only the git-tracked robot Deploy Directory.
- **Never treat Penguin Quality's `rules/default.yaml` or `rules/names.yaml` as the live files** — always edit the live Deploy Directory pointed to by `%LOCALAPPDATA%/PenguinQuality/settings.json` (`deploy_directory`).
- **No yellow** — a Rule either passes or produces a Red Failure; tune thresholds so healthy Matches stay Green and real Failures go Red.

## Workflow

### 1. Locate the Deploy Directory and corpus

Read `%LOCALAPPDATA%/PenguinQuality/settings.json` to find `deploy_directory` (holds `rules.yaml` and `names.yaml`) and `season_directory` (if set).
Default Backtest corpus combines:
- Local Library: `%LOCALAPPDATA%/PenguinQuality/sessions`
- Google Drive season folder (e.g. `G:/Shared drives/Popcorn Penguins/RobotLogs/2026-Rebuilt` or `2026-Offseason`; pass `--season "<dir>"` to target a specific season or event tree).

Read `<deploy_directory>/rules.yaml` and `<deploy_directory>/names.yaml` to see existing Rule IDs, naming conventions, and field paths.

### 2. Identify exact logged field(s)

- Check `<deploy_directory>/names.yaml` and the robot repo's Java/Kotlin sources for exact AdvantageKit / NT4 signal paths.
- If uncertain of the exact field path or behavior during a known Failure Match, inspect the `.wpilog` with `/scope` before drafting the Rule.

### 3. Check for overlapping Rules

- Search `<deploy_directory>/rules.yaml` for any Rule that already watches the same field(s) or the same Failure.
- If one exists, Backtest it first (`--deploy <deploy_directory> --rule-id <existing_id>`) to see whether it is already catching the Failure, missing it, or broken (e.g. Red on every Match from missing fields or single-loop glitches).
- Prefer tuning the existing Rule in place and keeping its `id` so Report history lines up. Add a new Rule only when it targets a distinct Failure.
- If a new Rule supersedes an existing one, ask the user before removing the old Rule. Never silently delete or rewrite an unrelated Rule.

### 4. Draft a candidate Rule

Choose a named check (single-pass cached measurement) and either `op`/`value` or an optional CEL `expr:` (never both on the same Rule):

| `check` | Target | Default pass | CEL `expr` variables (`true` = PASS) |
|---|---|---|---|
| `min`, `max`, `last`, `delta` | `field` / `fields` | `op` + `value` | `value`, `min`, `max`, `last`, `first`, `delta`, `count`, `field`, `name` |
| `always_true`, `never_true` | `field` / `fields` | `bad_s == 0.0` | `bad_s`, `true_s`, `false_s`, `ok`, `count`, `field`, `name` |
| `path_resistance` | `.hoot` + PDH | `ohms <= value` | `value`, `ohms`, `mohms`, `windows`, `name`, `device`, `can`, `bus` |
| `reboot` | Timeline | `reboots == 0` | `value`, `reboots`, `sessions`, `gap_s`, `max_gap_s`, `ok` |
| `source_gap` | `source` / `sources` | `!missing && gap_s == 0` | `value`, `source`, `missing`, `gap_s`, `max_gap_s`, `gap_count`, `covered_s`, `window_s`, `files`, `ok` |

Rule options:
- `when`: `prematch` | `postmatch` | `both` (default `both`)
- `window`: `enabled` | `full` | `utility_mode` (default `enabled` inside the Match or Prematch Utility Mode span)
- `on_missing`: `fail` (default) | `skip`
- `note`: short pit-crew action to take when Red

### 5. Backtest against past Matches (read-only)

Run the release binary (build once with `cargo build --release` in `C:/Users/ryan/Dev/PenguinQuality` if missing):

```powershell
C:\Users\ryan\Dev\PenguinQuality\target\release\penguin-quality.exe backtest `
  --rule-yaml "id: batt_sag`ntitle: Battery Voltage Sag`nfield: /SystemStats/BatteryVoltage`ncheck: min`nexpr: 'value >= 8.5'`nwhen: postmatch" `
  --season "G:\Shared drives\Popcorn Penguins\RobotLogs\2026-Rebuilt" `
  --json
```

Useful filters:
- `--event ChezyChamps` (case-insensitive substring)
- `--day 2026-10-06` or `--from 2026-09-01 --to 2026-11-30`
- `--season-only` / `--library-only`
- `--rule-file <tmp.yaml>` for multi-line or multi-field candidate Rules

### 6. Tune the threshold using the measured distribution

Inspect the Backtest JSON/summary:
1. Check `red / total` (`red_pct`) and `stats` (`min`, `p50`, `p90`, `max`).
2. Verify known Failure Matches appear in `red_matches`.
3. Check if healthy Matches are tripping false Reds — if so, refine the threshold or add a CEL guard (e.g. `bad_s < 0.25` to ignore single-loop camera glitches, or `value >= 8.0 && delta > -4.5`).
4. Re-run Backtest after each tweak until the Red set matches real pit-actionable Failures. Show the user the final Red rate, which Matches Redded, and the measured `min / p50 / p90 / max` values.

### 7. Edit the Deploy Directory Rules File and verify

1. Add the tuned Rule to `<deploy_directory>/rules.yaml`, or update the existing Rule in place per step 3 (and add a pit-crew alias to `<deploy_directory>/names.yaml` if the field is new).
2. Validate compilation and results against the live Deploy Directory:

```powershell
C:\Users\ryan\Dev\PenguinQuality\target\release\penguin-quality.exe backtest `
  --rule-id <new_rule_id> `
  --season "G:\Shared drives\Popcorn Penguins\RobotLogs\2026-Rebuilt"
```

3. Report the exact YAML added, the Backtest summary, and remind the user to commit the Deploy Directory change in the robot repo.

## Examples

**Glitch-tolerant camera disconnect (CEL on `always_true`):**
```yaml
- id: cameras
  title: Cameras Disconnected
  fields:
    - /Vision/Camera0/Connected
    - /Vision/Camera1/Connected
  check: always_true
  expr: "bad_s < 0.25"
  note: Camera dropped >250ms. Check USB/Ethernet latch and coprocessor power.
```

**Battery sag under load (CEL on `min`):**
```yaml
- id: battery_sag
  title: Battery Voltage Sag
  field: /SystemStats/BatteryVoltage
  check: min
  expr: "value >= 8.0"
  when: postmatch
  note: Battery sagged below 8.0V under load. Load-test battery and check breaker/Andersons.
```

**Prematch Utility Mode check (`window: utility_mode`):**
```yaml
- id: prematch_flywheel
  title: Flywheel Spin-Up
  field: /Shooter/FlywheelVelocityRps
  check: max
  op: gte
  value: 55
  when: prematch
  window: utility_mode
  note: Flywheel did not reach target speed during Prematch.
```
