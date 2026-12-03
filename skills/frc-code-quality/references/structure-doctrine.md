# Structure Doctrine

*For a robot codebase that's easy to debug, reason about, and guardrail with AI.*
*Companions: [testing-doctrine.md](testing-doctrine.md), [ai-first-principles.md](ai-first-principles.md), [context-glossary.md](context-glossary.md). Worked anti-example: [examples/2026-robot-anti-patterns.md](examples/2026-robot-anti-patterns.md). Reference implementation: [examples/2026-revamp-patterns.md](examples/2026-revamp-patterns.md).*

---

## Core thesis: untestable and badly-structured are the same defect

Bad structure forces bad tests. The mock-swamp and the god-class are one problem — fix structure and the natural test is a guard test, not a mirror. Every law below reacts to the same failure mode: scattered IO reach-through, mutable coordinator state, and tests that mock the world instead of asserting contracts.

---

## Law #1 — Enforce, then test

Every safety/robustness invariant is **proved twice**: enforced in code (clamp/guard that *prevents* the violation) AND verified by a gate test (proving the guard can't regress).

This requires **one chokepoint per actuator.** Exactly one place commands each actuator; every path funnels through it; it guards unconditionally; the test targets it.

### Enforcement location splits with control location

- **Subsystem chokepoint** (above IO boundary) — gate-testable. **Robustness:** non-finite command → neutral (0 V).
- **Firmware config** (`VoltageConfigs`, `SoftwareLimitSwitchConfigs`, current limits) — not gate-testable, but **unbypassable** across every control path. **Magnitude** limits often live here.

### The do-both discriminator

Duplicate across subsystem clamp **and** firmware config only when all three hold:
1. **Safety-critical** — breach risks broken-robot / out-for-comp.
2. **Layers fail independently** — Java vs CAN/firmware-config are different failure modes.
3. **Added layer is fail-functional** — broken clamp under-ranges; firmware limit still catches overrun.

Feed both from **one shared constant** (`MAX_POSITION`, `MAX_FLYWHEEL_VOLTS`). See revamp patterns for Shooter (firmware-only cap) vs IntakePivot (both layers).

---

## Law #2 — Dumb IO, smart subsystem

- **IO is dumb:** pure translation to the vendor API. No logic, clamps, or decisions — else sim and real could guard differently.
- **Subsystem owns every invariant** and is the **only** caller of its IO. `io`/`inputs` never exposed.
- **Chokepoint is per-actuator, not per-method.** Public convenience methods funnel through ONE private guarded `apply()` per actuator.

### Which guards apply to which command mode

- **Position/limit safety** — mode-independent; every path including raw voltage.
- **Setpoint correctness** — closed-loop only.
- **SysId escape** — explicitly named unsafe/characterization mode, never implicit in match code.

### Dumb IO does NOT mean the loop is ours

- **Subsystem control** — WPILib PID/FF in subsystem; loop unit-testable on frozen clock.
- **Firmware control** — subsystem hands setpoint to IO; Phoenix 6 runs loop below boundary. IO still dumb; loop not unit-testable. See testing doctrine for substitutes.

---

## Law #3 — Coordinator boundary + pure transition function

### (a) Coordinator calls subsystem PUBLIC API only

Never `.io`, never `.inputs`. Coordinator expresses intent; subsystem-specific logic lives in the owning subsystem.

### (b) Transition logic is a pure function

```java
SuperState nextState(SuperState wanted, SuperState current, Inputs in)
```

- `Inputs` = plain `record` of **already-read values**, NOT subsystem references.
- Coordinator builds `Inputs` from public API **once per loop**, calls `nextState`, translates result to intent calls. Sensor data crosses at **exactly one seam**.

**Gate testing:** property tests over the whole `Inputs` domain (no deadlock, every state escapable). Dispatch: recording spies on public API through real `periodic()` — assert commanded values, not `verify(io)`.

Concrete test layout: [2026-revamp-patterns.md](examples/2026-revamp-patterns.md).

---

## Law #4 — Cross-subsystem procedures are named, testable units

Logic spanning subsystems (indexing, jam recovery, beam-break handoff) becomes **first-class named commands/sequences**, each independently testable — NOT inline coordinator code.

The thin coordinator owns `nextState` + dispatch ("in FEEDING, run `FeedSequence`"). One state machine arbitrates; sequences are dispatched units.

> **Rejected:** multiple small coordinators — recreates the god-class one level down.

### When to extract

Extract when flows are **timed multi-step** across subsystems. Do **not** invent a `FeedSequence` around a single-line apply — that's ceremony. Pre-commit the rule; extract when the trigger fires. See revamp patterns for a season where Law #4 was deferred correctly.

---

## Command-based = substrate, state machine = policy

- **State machine (`nextState`)** = policy: what state to be in.
- **Command scheduler** = substrate: requirement arbitration, `end(interrupted)` cleanup, default commands, Law #4 sequences, PathPlanner/Choreo autos.
- **Dropped:** giant nested `SequentialCommandGroup` coordination trees.
- **Determinism:** `CommandScheduler.run()` inside a manually-stepped loop is gate-deterministic.

AdvantageKit `Subsystem` + `IO` + `IOInputs` is KEPT — load-bearing for Laws #1/#2 and SimIO.

---

## Before / after

| | God-class (before) | Doctrine (after) |
|---|---|---|
| Actuator commands | scattered; coordinator reaches `.io` | one guarded `apply()` per actuator in owning subsystem |
| Sensor reads | scattered `.inputs.*` | one `Inputs` record from public API |
| Transition logic | mutable fields + large switches | static `nextState(wanted, current, Inputs)` |
| Cross-subsystem flow | inline in coordinator | named sequence units when timed |
| Test | mock subsystems, poke state | gate contracts + capped flow ITs |

Full before picture: [2026-robot-anti-patterns.md](examples/2026-robot-anti-patterns.md).
