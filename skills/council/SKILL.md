---
name: council
description: Call when running an idea past a multi-model council.
argument-hint: "<idea, plan, or question to evaluate>"
disable-model-invocation: true
---

# Council

Runs an idea, design, or question past a panel of independent Cursor models in parallel, then synthesizes consensus, disagreements, and unique insights.

Works in **T3 Code** (any parent model, including Claude) via `delegate_task`, and in **Cursor IDE** via custom subagents. If neither `delegate_task` nor Cursor `Task` is available, stop and say this skill needs T3 Code or Cursor IDE.

## Roster

Members are Cursor models. In T3, dispatch them with `target.providerInstanceId: "cursor"` even when the parent is Claude.

| Member | Model ID | Cursor IDE Subagent | Notes |
|---|---|---|---|
| Opus 5.5 | `claude-opus-5-5` | `council-opus-5-5` | |
| Fable 5.2 | `claude-fable-5-2` | `council-fable-5-2` | Cursor-only — never route to another provider |
| Neon 4 | `gemini-4-neon` | `council-neon-4` | |
| Grok 4.6 | `grok-4.6` | `council-grok-4-6` | |

If the user explicitly narrows or overrides the roster (e.g., "skip neon" or "add grok 4.7"), honor that override for the run; otherwise invoke the full roster.

---

## Workflow

### Step 1: Build a Self-Contained Brief

Child agents have **no parent conversation history**. Assemble a concise, neutral brief before fanning out:

1. **Extract the idea**: Use the text after `/council`. If no argument was passed, extract the idea, plan, or question currently being discussed in the thread (ask the user if nothing is in context).
2. **Include essential context**: Add relevant goals, constraints, and workspace file paths so members can inspect files read-only if needed.
3. **Stay neutral**: Do not state your own opinion or nudge the council toward a preferred conclusion.

### Step 2: Prepare the Member Prompt

Send the **exact same prompt** to every council member so responses are independent and directly comparable:

```markdown
You are an independent member of a multi-model council evaluating the idea below.
Work read-only: you may inspect referenced workspace files if helpful, but do not edit files, run destructive commands, or spawn subagents.

## Idea to Evaluate
<self-contained brief and relevant context/paths>

## Required Response Format
Keep your answer sharp, direct, and grounded:
1. **Stance** — 1–2 sentence take (avoid fence-sitting).
2. **Strongest Case For** — Key upsides and why this could succeed.
3. **Biggest Risks & Blind Spots** — Failure modes, hidden costs, or flawed assumptions.
4. **Alternatives or Refinements** — Concrete tweaks or better options to consider.
5. **Bottom-Line Recommendation** — Clear next step.
```

### Step 3: Dispatch All Members in Parallel

Choose the execution path matching your current environment:

#### Path A — T3 Code (`delegate_task` is available)

Use this path whenever `delegate_task` exists, including when the parent model is Claude.

1. Call `orchestrator_capabilities` once (if not already called in this thread) and confirm the `cursor` provider is enabled.
   - Because `orchestrator_capabilities` returns a shortened model list by default, verify unlisted models (such as `claude-fable-5-2`) using `orchestrator_capabilities` with `search` before treating a model as missing.
2. Launch every available member **in parallel in a single turn** with `delegate_task`:
   - `title`: `"Council: <Member>"` (e.g., `"Council: Fable 5.2"`)
   - `role`: `"review"`
   - `isolation`: `"shared"`
   - `mode`: `"async"`
   - `target`: `{ "providerInstanceId": "cursor", "driverKind": "cursor", "model": "<Model ID>" }`
   - `task`: the member prompt from Step 2
3. Follow each running delegate's `next` instruction. Do **not** poll `task_status`, sleep, or loop while members are running.
4. Once all members finish, gather their responses (via completion payload, `task_status`, or `t3_thread_read`).

#### Path B — Cursor IDE (`delegate_task` is not available)

1. Launch the matching custom subagents (`council-opus-5-5`, `council-fable-5-2`, `council-neon-4`, `council-grok-4-6`) **in parallel in a single turn** using the `Task` tool with the member prompt from Step 2.
2. Each subagent lives in `~/.cursor/agents/council-<slug>.md` with its pinned `model` and `readonly: true`.

#### Strict Model Integrity (Both Paths)

- **Never silently substitute another model or provider.** In particular, `claude-fable-5-2` is Cursor-only — never route it to `claudeAgent` or another provider, and never fall back to running the parent model multiple times pretending to be distinct council members.
- If a member's model or subagent is unavailable, run the remaining available members and report the unavailable one clearly in the synthesis.

### Step 4: Synthesize the Council Report

Preserve each member's distinct reasoning instead of averaging everything into generic advice. Use this structure:

```markdown
# Council Report: <Short Topic Title>

## Consensus
- Points where most or all members agree.

## Key Disagreements & Trade-offs
- **<Topic>**: <Models on Side A> argue X, while <Models on Side B> argue Y.

## Standout Insights
- Notable risks, edge cases, or ideas surfaced by only one member (credit the member).

## Individual Takes
- **Opus 5.5** (`claude-opus-5-5`) <thread link if in T3 Code>: <2–4 sentence summary of stance, top risk, and recommendation>
- **Fable 5.2** (`claude-fable-5-2`) <thread link if in T3 Code>: <...>
- **Neon 4** (`gemini-4-neon`) <thread link if in T3 Code>: <...>
- **Grok 4.6** (`grok-4.6`) <thread link if in T3 Code>: <...>

## Verdict
<Synthesized recommendation and concrete next step. Note any unavailable or failed member here.>
```

When referencing child threads in T3 Code, always cite each thread by its verbatim `link`.

---

## Updating the Roster

To add, remove, or swap council members later:
1. Update the **Roster** table at the top of this file with the exact Cursor model ID.
2. If also using `/council` in Cursor IDE (outside T3 Code), add or update the matching `~/.cursor/agents/council-<slug>.md` file.
