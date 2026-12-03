---
name: frc-code-quality
description: Rules for writing and reviewing FRC robot code — tests, subsystems, IO, coordinators. Use when writing or reviewing a subsystem, an IO class, a test, a state machine/coordinator, when choosing a sim/test substitute, or when deciding what is worth testing. Distilled doctrine; deep reasoning lives in references/. Do not assume a specific repo — infer from the open workspace or ask.
---

# FRC Code Quality

Operational rules for a well-tested, easy-to-debug FRC robot codebase developed **primarily with AI**. This is the checklist you read while coding. The `references/` docs hold the full reasoning and proofs — open one only when a rule's *why* is challenged. Concrete repo examples live in `references/examples/` — open only when you need a pattern from a past season.

**Repo:** do not assume a project name. Infer from the open workspace (`build.gradle`, package layout) or ask.

The whole doctrine reduces to two goals: **keep gate red trustworthy** (so AI's test-signal stays honest) and **make invariants true by construction** (so no code path — human or AI — can break them).

---

## Testing

**One principle: a test catches a regression of behavior.** It states how code should be used and behave, and fails when that behavior breaks. Not coverage. "Every public method gets a test" produced tautological mock-verify slop — never a justification.

**Contracts vs flows** — two test shapes:
- **Contract** (gate lane) — single chokepoint or pure function; property over an input domain ("for ALL inputs, command is finite and within limits"). Most gate tests are contracts.
- **Flow** (full lane) — match-meaningful **scenario**: multi-step, cross-subsystem, observable outcome (intake seats note → spin-up gate → hopper feeds; auto segment completes). Not every subsystem method is a flow.

**Guard test vs mirror test** — the single most important distinction. Measured by how many *distinct correct* implementations pass:
- **Guard** — a whole class of correct impls passes; every wrong behavior fails. Asserts a property/contract. Survives a correct refactor, dies on a behavior change. The only kind worth its build time.
- **Mirror** — exactly one impl passes: the current one, line-for-line. Fires on every change, so red can't tell "regression" from "rename." Delete on sight. (e.g. `verify(io).setX()`.)
- **Rule:** a regression test must *survive a correct refactor and fail a behavior change.*
- **A guard test invokes the real chokepoint; it never reproduces it.** Extract the pure step and have both production and test call it.

**Red means stop — in the gate lane only.** Gate (`./gradlew test`) must be 100% deterministic + 100% guard. Flaky or mirror tests in the gate train "clear red without thinking" — existential under AI. Integration tests are a different job (see lanes below); full-lane red is investigate, not stop-the-world.

**IO boundary = unit-testability boundary.** Every subsystem splits at the `IO` interface. **Above** = smart subsystem (decisions, clamps, mode, `atSetpoint`) — deterministic, headless-testable. **Below** = IO impl + control loop (WPILib physics, CTRE firmware). Unit tests only test above the boundary.

**Where the loop runs decides what's unit-testable:**
- **Subsystem control** — WPILib PID/FF in our code → unit-testable on a frozen clock → **SimIO**.
- **Firmware control** — Phoenix 6 runs the loop below the boundary → gate-test above-boundary logic with a **feedback-injection fake**; real loop in full lane only.

| Substitute | Use for | Why |
|---|---|---|
| **SimIO** | Subsystem control | Deterministic, library-maintained. No `measurementStdDevs`. |
| **Feedback-injection fake** | Firmware control (gate) | Records boundary crossings; inject feedback; no dynamics to be wrong about. |
| **Mock IO** | Fault/disconnect ONLY | Anything else = mirror. |
| **maple-sim** | Drivetrain / pose / contact (full lane) | Unseedable RNG → weaker tier. |
| **Dynamics-model fake** | **Avoid** | Hand-rolled physics you can get wrong. |

**Determinism** — required in the **gate** (frozen clock, no RNG, tolerance bands). Full lane may use real time, maple-sim, or Phoenix firmware sim — accept some flake; do not over-invest in de-flaking if it degrades the test.

**Invariants over examples.** Default = properties over the input domain. Never assert a tuned constant's value — assert the invariant it must never violate.

**Non-negotiable guards** — always gate-tested before ship (cost-defined, AI-cannot-skip):
- **Safety:** never past hard stop; never opposing directions; never stall into a stop.
- **Robustness:** no entry point throws/NaN on adversarial input; no state-machine deadlock; no brownout command.

**80-20 prioritization** — applies *above* non-negotiable guards. Test major logic contracts in gate + a **small capped set** of scenario ITs in full lane. Long tail optional. 80-20 does **not** mean skip safety guards or mirror-test everything else.

**Two lanes:**

| | Gate (`./gradlew test`) | Full (`./gradlew integrationTest`) |
|---|---|---|
| **Purpose** | Contracts + non-negotiable guards | Flows + below-boundary smoke |
| **Determinism** | 100% — nondeterminism barred | May flake — accept it |
| **Red means** | Stop and look (merge-blocking) | Investigate (not merge-blocking) |
| **Quality bar** | 100% guard, no mirrors | 100% guard, no mirrors |

**Full lane scope (capped):**
- **Seam ITs** — one per critical architecture boundary (coordinator → subsystems, sensor → state machine). Run pre-comp; modest stability investment OK.
- **Comp-scenario ITs** — 2–3 season-specific flows when they exist. Pre-comp / nightly; explicitly flake-tolerant; wide end-state relation bands.
- **Cap** — add a new IT only when comp or integration testing proves a gap.

---

## Structure

**Untestable and badly-structured are the same defect.** God-classes that reach into `.io`/`.inputs` force mock-swamp tests. Four laws fix both. See `references/examples/2026-robot-anti-patterns.md` for a worked anti-example.

**Law #1 — Enforce, then test.** One chokepoint per actuator; clamp + guard test. Robustness (non-finite → 0 V) in subsystem chokepoint; magnitude limits often in firmware config (`VoltageConfigs`, `SoftwareLimitSwitchConfigs`). **Do-both discriminator** for parallel redundancy: safety-critical + layers fail independently + added layer is fail-functional.

**Law #2 — Dumb IO, smart subsystem.** IO = pure vendor translation. Subsystem owns invariants; `io`/`inputs` never exposed. One private guarded `apply()` per actuator.

**Law #3 — Coordinator boundary + pure transition function.** Public API only from coordinator. `static nextState(wanted, current, Inputs)` with plain `Inputs` record. Gate: property tests on `nextState`; dispatch tested via recording spies on public API through real `periodic()`.

**Law #4 — Cross-subsystem procedures are named, testable units.** Timed multi-subsystem logic → named `Command`/sequence units dispatched from coordinator — NOT inline coordinator code. Extract when timed flows exist; don't invent ceremony for single-step applies.

**Command-based = substrate, state machine = policy.** AdvantageKit `Subsystem`+`IO`+`IOInputs` kept.

---

## References

- `references/testing-doctrine.md` — full testing reasoning, lane policy, substitutes.
- `references/structure-doctrine.md` — four laws in full.
- `references/ai-first-principles.md` — why every rule is AI-first.
- `references/context-glossary.md` — glossary + verified determinism records.
- `references/examples/` — repo-specific before/after patterns (open when implementing).
