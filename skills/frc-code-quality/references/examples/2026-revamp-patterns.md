# Example: 2026-RobotRevamp Patterns

*Reference implementation from one season's revamp. Paths are illustrative — adapt to your repo layout.*

---

## Structure: thin `Superstructure` coordinator

Location: `…/subsystems/superstructure/`

- **`Superstructure.nextState`** — static pure function. `Inputs` is a small `record` of already-read values (`hasNote`, `flywheelAtSpeed`), never subsystem refs.
- **`periodic`** — builds `Inputs` from public API at one seam, calls `nextState`, then `applyState`.
- **`applyState`** — dispatch only via subsystem public API (`shooter.stop()`, `pivot.setTargetPosition(...)`). Every clamp lives in the subsystem the call lands on.

---

## Gate tests (contracts)

### Pure transition — `SuperstructureNextStateTest`

9 property tests over the whole input domain (e.g. 4×4×2×2): never null, deterministic, IDLE always escapable, SHOOTING only from SPINNING_UP when `flywheelAtSpeed`.

### Dispatch — `SuperstructureApplyStateTest`

7 tests. Coordinator output *is* the commands issued. Recording spies on subsystem public API; real `periodic()` runs. Assert **commanded setpoint values**, not `verify(io)`.

### Drive — desaturation guard

Extract pure step `Drive.desaturatedSetpointStates(...)`; `runVelocity` and `DesaturationInvariantTest` both call it. Domain sweep over `ChassisSpeeds`.

### Curve — `DriveCommandsCurveTest.curve_monotonicallyIncreasing`

Domain loop; any monotonic curve passes. Model for property-style gate tests.

### Firmware-control subsystem — `ShooterIOFake` + `ShooterTest`

Feedback-injection fake (no dynamics). 12 gate tests on above-boundary logic: finite-guard, mode, `atSetpoint`, clamps. Inject tolerance in tests — do not pin tuned constants (bad: `*DefaultTolerance*` pinning `FLYWHEEL_TOLERANCE_BEFORE_SHOT = 0.5`).

### Shooter enforcement split (Law #1)

`commandFlywheel()` — finite-guard only in subsystem chokepoint. ±12 V cap in `flywheelConfig()` firmware config (`ShooterConstants.java`). IntakePivot 0–120° uses do-both (subsystem clamp + `SoftwareLimitSwitchConfigs`).

---

## Full lane (flows)

### Seam IT — `SuperstructureCycleIT`

`@Tag("integration")`. Real subsystems + firmware sim. Wide-band end-state relations: note seats through sensor seam; SHOOTING reached through spin-up gate; hopper feeds. Tier: seam IT — run pre-comp; not merge-blocking.

### Law #4 status in this revamp

Cross-subsystem procedures in the original robot (254-push, jam recovery, beam-break handoff) were **timed multi-step**. This revamp's flows were **single-step state applies** — no `FeedSequence` extracted yet (would be ceremony around one line). Rule pre-committed in `Superstructure` javadoc: when timed feeding returns, extract named `Command` units dispatched from `applyState`.

### Comp-scenario ITs

Add 2–3 season-specific flows (score cycle, key auto) when match plan stabilizes. Pre-comp / nightly; flake-tolerant.

---

## Determinism proofs (from this revamp)

- **`FlywheelSimDeterminismTest`** — SimIO bit-identical under stepped clock (see context-glossary).
- **Phoenix 6 firmware sim** — requires real time + `Unmanaged.feedEnable`; ITs use `forkEvery=1`. See context-glossary "Phoenix 6 firmware-sim."

---

## Adding a new project

When starting a new revamp repo, add `references/examples/<project-name>.md` with your concrete paths and test names. Keep this file as historical reference only.
