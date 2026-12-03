# Context: Glossary + Verified Records

*The language we use for a well-built FRC robot codebase, plus source-cited proofs behind determinism rules.*
*Companions: [testing-doctrine.md](testing-doctrine.md), [structure-doctrine.md](structure-doctrine.md), [ai-first-principles.md](ai-first-principles.md). Repo examples: [examples/](examples/).*

The terms below are one-liners; full treatment is in the doctrine docs. **Verified records** at the bottom are the source dives that prove determinism rules.

---

## Glossary

- **Test** — statement of how code should behave, written to fail on regression. → testing.
- **Regression** — code no longer honoring promised behavior/interface. → testing.
- **Contract (test)** — gate-lane test: chokepoint or pure function; property over input domain. → testing "Contracts vs flows."
- **Flow (scenario IT)** — full-lane test: multi-step match-meaningful outcome across subsystems. → testing "Contracts vs flows."
- **Guard test** — large class of correct impls passes; survives refactor, dies on behavior change. → testing.
- **Mirror test** — exactly one impl passes; delete on sight. → testing.
- **Mirror-test corrosion** — mirrors train "edit test green" → clears real regressions too. → ai-first.
- **Red means stop** — gate-lane reflex only; full-lane red = investigate. → testing.
- **Determinism** — same inputs → same result. Required in gate; not required in full lane. → testing.
- **IO boundary = unit-testability boundary** — above = testable subsystem; below = someone else's loop. → testing.
- **Subsystem vs firmware control** — where the loop runs. → testing + structure Law #2.
- **SimIO / feedback-injection fake / Mock IO / maple-sim / dynamics-model fake** — substitute menu. → testing.
- **Invariants over examples** — properties over input domain, not `X→Y`. → testing.
- **Non-negotiable guards** — safety + robustness invariants; always gate-tested before ship. (Formerly "hard floor.") → testing.
- **80-20 prioritization** — major contracts in gate + capped scenario ITs; long tail optional. Does not skip non-negotiable guards. → testing.
- **Competition failure model** — severity scale (match < day < comp < broken robot). → testing.
- **Gate vs full lane** — merge-blocking deterministic gate vs investigate-only integration lane. → testing.
- **Tiered full lane** — seam ITs (pre-comp, modest stability) + comp-scenario ITs (flake-tolerant); capped count. → testing.
- **Enforce-then-test** (Law #1), **Dumb IO / smart subsystem** (Law #2), **Coordinator + pure `nextState`** (Law #3), **Named cross-subsystem units** (Law #4) → structure.
- **Do-both discriminator** — when to enforce in both subsystem clamp and firmware config. → structure Law #1.

### Rejected / superseded language

- **"Misbehavior"** as test trigger → *regression of behavior*.
- **Coverage** as governing principle → rejected.
- **"Can the AI reconstruct this test?"** as guard/mirror discriminator → wrong; use equivalence-class size.
- **"Hard floor"** → renamed **non-negotiable guards** (same substance, clearer vs 80-20).
- **"Red means stop" for all tests** → gate only; full lane is investigate.

---

## Verified record: SimIO determinism

WPILib sims are deterministic under test with one suppressible knob. Proof: `FlywheelSimDeterminismTest` + allwpilib source dive (see [2026-revamp-patterns.md](examples/2026-revamp-patterns.md)).

- **Physics math — bit-identical** under stepped `update(dt)`; native Eigen; zero RNG in core path.
- **Injected noise — off by default.** `LinearSystemSim` adds Gaussian noise only when `measurementStdDevs` passed; `Random` is unseeded with no public seeder. **Rule: SimIO without measurement stddevs. No exceptions.**
- **Timing — deterministic when stepped** with `SimHooks.pauseTiming()`.

Cross-platform last-ULP drift doesn't bite — tests assert relations in tolerance bands, not bit values.

---

## Verified record: maple-sim (full lane exception)

maple-sim wrapper injects unseedable RNG (steer encoder offset in field initializer, gyro noise, spawn variance). No determinism mode.

→ Full lane only. Relation assertions with wide bands. Never gate.

---

## Verified record: Phoenix 6 firmware-sim (full lane exception)

Firmware sim enable heartbeat runs on wall-clock thread — device won't actuate under frozen clock. Requires real time + `Unmanaged.feedEnable`. Sim TalonFX singletons per CAN ID → `forkEvery=1`.

→ Gate: feedback-injection fake on above-boundary logic. Full lane: real-time end-state relation ITs. Never gate.

Mitigation: boot-time config-apply CAN timeout can revert firmware limits → `PhoenixUtil.tryUntilOk` + `Alert` on real IO.
