# AI-First Principles

*The cross-cutting constraint. Why the testing and structure doctrines look the way they do.*
*Read [testing-doctrine.md](testing-doctrine.md) and [structure-doctrine.md](structure-doctrine.md) first; this ties them together.*

---

## The constraint

This codebase is developed **primarily with AI.** Tests, structure, and docs serve AI comprehension and AI-guardrailing as much as human regression-catching. Several rules exist *only* because of this — they would be weaker advice in a purely-human codebase.

---

## Why each rule is an AI-first rule

### Mirror tests are actively dangerous, not just low-value

Under AI, mirror tests go red on correct refactors → train "edit test green" reflex → that reflex clears real regressions. The mirror dismantles the gate reflex that makes guard tests work. → *Guard vs mirror* in testing doctrine.

### Non-negotiable guards are defined by cost, not discipline

An AI will rationalize past "you should test this." It won't rationalize past "silent failure of this invariant costs the comp." Non-negotiable guards (safety + robustness) always get gate tests before ship. 80-20 applies *above* that floor. → *Non-negotiable guards*, *80-20* in testing doctrine.

### One chokepoint per actuator = nowhere for the AI to go wrong

No future code path can violate a safety invariant — there's nowhere else to reach the motor. Structure makes invariants true by construction. → *Law #1*, *Law #2* in structure doctrine.

### Pure functions and named units make the AI's job small and checkable

`nextState(wanted, current, Inputs)` and named sequence units let the AI test one isolated, mockless unit at a time. God-classes are AI-hazardous. → *Law #3*, *Law #4*.

### Gate determinism protects the only signal the AI trusts

The AI's primary feedback loop is **`./gradlew test`**. A flaky **gate** test poisons that signal like a mirror — "re-run until green." Full determinism in the gate keeps red meaningful.

**Full lane is explicitly not the AI's loop.** Integration tests may flake; full-lane red is investigate, not merge-block. The AI must not treat `./gradlew integrationTest` like the gate — quarantining nondeterminism to full lane is what lets us accept industry-realistic IT flake without corrupting AI feedback. → *Red means stop*, *Test lanes* in testing doctrine.

### Firmware control is an AI-legibility trade, made knowingly

The loop below the IO boundary isn't AI unit-testable. Accepted for identical-sim-and-real + CPU offload. AI still gets deterministic gate on above-boundary logic via feedback-injection fake; firmware loop checked in capped full-lane ITs only.

---

## The through-line

Every rule reduces to:

1. **Keep gate red trustworthy** — deterministic gate, guard-not-mirror, no slop in either lane.
2. **Make invariants true by construction** — one chokepoint, enforce-then-test, pure functions, dumb IO.

A human-only team can lean on memory. An AI-first codebase must encode both into structure and the gate suite, or they don't hold.
