# Testing Doctrine

*For a well-tested FRC robot codebase developed primarily with AI.*
*Companions: [structure-doctrine.md](structure-doctrine.md), [ai-first-principles.md](ai-first-principles.md), [context-glossary.md](context-glossary.md). Repo-specific case studies: [examples/](examples/).*

---

## The one principle: regression of behavior

A test states how code **should be used and behave**, written so it **fails when that behavior regresses**. It describes the contract; if the code stops honoring it, the test fires.

This replaces "coverage." Coverage — "every public method gets a test" — produced tautological mock-verify swamps. It is **not a goal** and never justifies a test.

A test earns its place only if it can fail for a real reason. "Regression" is broader than "a bug we found": it covers edge cases we've pinned *and* general drift from the contract.

---

## Contracts vs flows

Two shapes of test, mapped to two lanes:

| | Contract | Flow (scenario) |
|---|---|---|
| **Lane** | Gate (`./gradlew test`) | Full (`./gradlew integrationTest`) |
| **Shape** | Single chokepoint or pure function; property over input domain | Multi-step, cross-subsystem; match-meaningful observable outcome |
| **Examples** | "no setpoint past hard stop"; "`nextState` never deadlocks"; finite-guard on NaN input | "note seats and shoots"; "auto segment completes"; jam → recovery → resume |
| **Determinism** | Required | May flake — different job |

Everything on the robot ultimately serves the match, but **not every line of code is a flow**. Most code enables flows; gate tests guard the contracts that must never break silently. Full lane spot-checks a **small capped set** of scenarios you actually care about at comp.

See [examples/2026-revamp-patterns.md](examples/2026-revamp-patterns.md) for concrete test names.

---

## Guard tests vs mirror tests

The most important distinction. The discriminator is **equivalence-class size**: how many *distinct correct* implementations pass the test.

| | Guard test | Mirror test |
|---|---|---|
| Correct impls that pass | a large class | exactly one (the current one) |
| Survives a correct refactor | yes | no — fires on every change |
| What red means | a real regression | "you renamed something" |
| Discriminating power | full | zero (class = 1) |
| Asserts | a property/contract | a mechanism |

**Operational rule:** a regression test must survive a correct refactor and fail a behavior change.

> "Can the AI reconstruct this test from the code?" is **not** the rule — every test's expected value is readable off the code. The discriminator is equivalence-class size.

### Why this matters more under AI

Mirror tests go red on correct AI refactors constantly. That trains the human and the AI to edit tests green by reflex — and the same reflex then clears *real* regressions. See [ai-first-principles.md](ai-first-principles.md).

### A guard test must call the REAL chokepoint, not a copy

An invariant test that re-implements the logic it guards is a mirror in disguise — it stays green when production regresses, because it checks its own copy.

**Tell:** if a test contains a second copy of the behavior it protects, it's a mirror, however property-shaped the assertions look. Extract the pure step; have production and test both call it. Case study: Drive desaturation — [2026-robot-anti-patterns.md](examples/2026-robot-anti-patterns.md).

### A coordinator's output IS the commands it issues

A dispatcher has no measured output — its behavior is *which subsystem commands it issues in which state*. That looks like `verify(io).setX()` but isn't — **assert the value that crossed the seam, not that a call happened.**

- Seam = subsystem **public API**, not `.io`.
- Assert **commanded setpoint value** and **state it belongs to** — a contract, not a mechanism.
- Recording spies + real `periodic()` → guard, not mirror. See revamp patterns for `SuperstructureApplyStateTest`.

---

## Red means stop — gate lane only

The reflex **red → stop and look** applies to **`./gradlew test` only.** Two things destroy it in the gate (both train you to clear red without thinking):
- **Flaky tests** → "re-run until green."
- **Mirror tests** → "edit the test to match the code."

A gate suite that is 100% deterministic AND 100% guard tests is the only config where gate red reliably means a real regression — the only config where AI (and humans) keep believing red.

**Integration tests are a different job.** Industry practice (and experience): IT/E2E will always have *some* flakiness; the work to eliminate it often makes the test worse (over-mocking, brittle timing, asserting implementation). We accept that in the full lane — wide relation bands, investigate on red, **do not merge-block on full-lane red.** Do not import that flake tolerance into the gate.

---

## Determinism

Same inputs → same result, every run, forever. **Required in the gate.** The only total defense against flakiness there.

Achieved in gate by:
- **Manual time-stepping** — `SimHooks.pauseTiming()`, step N loops. Never real-time or `Thread.sleep` in the gate.
- **No RNG** (or seeded).
- **Tolerance bands** wider than any loop variance.

> Sim ≠ flaky. *Nondeterminism* = flaky. Physics sim with a frozen clock and no RNG does not flake in the gate.

### Substitutes that can't be frozen (full lane only)

Some substitutes carry a nondeterministic timebase we can't suppress. Both live **only** in the full lane:

1. **maple-sim** — unseedable RNG. (See context-glossary.)
2. **Phoenix 6 firmware sim** — enable heartbeat on wall-clock thread; device won't actuate under `SimHooks.pauseTiming`. (See context-glossary.)

**Do not over-invest in de-flaking these** if the cure narrows what the test proves. Prefer wide end-state relation bands and a capped IT count over heroic timing hacks.

---

## The IO boundary IS the unit-testability boundary

Every subsystem splits in two at the `IO` interface (structure Law #2):
- **Above** — smart subsystem: decisions, clamps, mode, `atSetpoint`. Plain Java, deterministic.
- **Below** — IO impl + control loop: WPILib physics, CTRE firmware, motor, sensor.

**A unit test can only test above the boundary.**

| | Subsystem control | Firmware control |
|---|---|---|
| Loop location | above boundary, our code | below boundary, CTRE firmware |
| Unit-testable | yes — frozen clock | no — loop needs wall-clock sim |
| Gate substitute | SimIO | feedback-injection fake |
| Full lane | optional | real firmware sim smoke |

Do **not** claw coverage back by unit-testing CTRE firmware or WPILib physics as if they were ours — that's a mirror against a library.

**What is above your boundary?** Test that deterministically in the gate. Test below-boundary in the full lane, real-time, relation-only.

---

## What stands in for hardware

| Substitute | Use | Lane |
|---|---|---|
| **SimIO** | Subsystem control | Gate |
| **Feedback-injection fake** | Firmware control above-boundary logic | Gate |
| **Mock IO** (Mockito) | Fault/disconnect ONLY | Gate |
| **maple-sim** | Drivetrain / pose / contact | Full |
| **Dynamics-model fake** | Avoid | — |

> **Feedback-injection fake vs dynamics-model fake.** The fake stores the last command and returns injected feedback — no model to be wrong. A fake that *computes* plant response re-implements physics you can get wrong.

> **SimIO rule:** construct sims WITHOUT `measurementStdDevs` (or pass 0). Unseeded Gaussian noise otherwise. Full proof: context-glossary.

Assert *relations* in ITs ("velocity enters band"; "feeds when at speed"), not bit-identical values.

---

## Invariants over examples

Default = **properties over the whole input domain**. Example tests (`input X → output Y`) are structurally blind — they catch only the one input you typed. Domain `for`-loops capture most value. Optional: jqwik/fuzz — not required.

### Never assert tuned constants

Test the **invariant the constant must never violate**, not its value. Bad constant inside all invariants = tuning judgment, correctly no red.

---

## Non-negotiable guards

Defined by **cost of silent failure**, not discipline — so the AI can't rationalize past them. **Always gate-tested before ship:**

- **Safety invariants** (broken robot / out for comp): never past a hard stop; never opposing directions; never stall into a hard stop.
- **Robustness invariants** (out for the day): no public entry point throws/returns NaN on adversarial input; no state-machine deadlock or unrecoverable state; no command that browns out.

**80-20 does NOT mean skip these.** They are the floor, not part of the 80% tradeoff.

---

## 80-20 prioritization

Not everything needs a test; testing every edge preserves neither velocity nor signal quality. The 80-20 rule: **guard tests on major logic contracts + a small capped set of scenario ITs catch most regressions** while keeping build and maintenance cost sane.

**Gate (most of the 80%):**
- Non-negotiable guards (always)
- High-impact logic: pure `nextState`, chokepoint properties, coordinator dispatch contracts
- Competition failure model for the rest: severity match < day < comp < broken robot — test where impact is high AND catchable in gate

**Full lane (spot-check the rest):**
- Seam ITs — one per critical architecture boundary
- 2–3 comp-scenario ITs when season flows exist
- **Capped** — add only when a gap is proven at comp or integration time

Below non-negotiable guards: long-tail edge cases = optional, often full lane, never mirror-test for coverage's sake.

---

## Test lanes: gate vs full

| | Gate | Full |
|---|---|---|
| Command | `./gradlew test` | `./gradlew integrationTest` |
| When | every push | pre-comp / nightly / on-demand |
| Merge-blocking | **yes** | **no** |
| Red means | stop and look | investigate |
| Determinism | 100% required | flake acceptable |
| Content | contracts + non-negotiable guards | flows + below-boundary smoke |
| Tags | excludes `@Tag("integration")` | `@Tag("integration")`, `forkEvery=1` for firmware sim |

Lanes separate by **blast radius, speed, and timebase — never by quality bar.** Full lane is still 100% guard, still NO mirrors. It relaxes *determinism* and *merge-blocking*, not the guard-vs-mirror bar.

### Tiered full lane

- **Seam ITs** — architecture boundaries (coordinator cycle, sensor seam). Run pre-comp; invest modestly in stability if cheap.
- **Comp-scenario ITs** — season match flows. Explicitly flake-tolerant; wide end-state relation bands; never per-step progress or tight numeric values.
- **Cap** — small fixed set. Fighting flake at the cost of test meaning is a net loss — prefer fewer, wider ITs over a large flaky suite nobody trusts.

"Full" must never become the room where slop or mirrors are allowed.
