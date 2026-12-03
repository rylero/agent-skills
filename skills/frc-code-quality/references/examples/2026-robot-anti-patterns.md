# Example: 2026-Robot Anti-Patterns

*Historical reference from a pre-revamp season codebase. Doctrine rules are generic; this file is the concrete "before" picture.*

---

## The god-class: `Superstructure`

One class (~717 lines) owning 8 responsibilities: state machine, jam detection/recovery, 254-style indexing, beam-break feed sequencing, pivot oscillation, shot simulation, hub tolerance, four feeding strategies. Two ~100-line switches (`handleWantedState()`, `applyStates()`).

### Structural violations (why tests had to be bad)

- **Reaches through subsystems into IO:** `intake.io.setIntakeArmVoltage(...)` — bypasses subsystem chokepoints.
- **Reads raw cross-subsystem sensor fields:** `shooter.inputs.feederVelocity`, `intake.inputs.intakeArmPosition`, `hopper.inputs.indexerSupplyCurrent`.
- **Public mutable state machine:** `wantedSuperState` / `currentSuperState` — tests poke internal fields directly.

### Test anti-patterns that followed

- **`SuperstructureTest`** — mocks 5 subsystems, sets `currentSuperState` / `hubSpinupActive` directly. Untestable structure produced untrustworthy tests.
- **`ShooterTest.setFeederVoltage_callsSetFeederVoltage`** — mirror: calls setter, `verify(io)` the setter was called. Delete on sight.
- **`DesaturationInvariantTest` (initial trap)** — looked like a property test but re-implemented desaturation locally. Delete desaturation from production → test stays green. Fix: extract `Drive.desaturatedSetpointStates(...)`; production and test both call it.

### Coverage swamp

"Every public method gets a test" produced tautological mock-verify tests across the codebase. Rejected as a governing principle — see testing doctrine.

---

## Before / after summary

| | Before (2026 god-class) | After (doctrine) |
|---|---|---|
| Actuator commands | scattered; coordinator reaches `intake.io.set…` | one private `apply()` per actuator in owning subsystem |
| Sensor reads | scattered `subsystem.inputs.*` | one `Inputs` record from public API per loop |
| Transition logic | mutable fields + ~100-line switches | static `nextState(wanted, current, Inputs)` |
| Cross-subsystem flow | inline in god-class | named `FeedSequence` / `JamRecovery` when timed |
| Test | mock 5 subsystems, poke state | property test on `nextState`; flow ITs capped |

Positive implementation: see [2026-revamp-patterns.md](2026-revamp-patterns.md).
