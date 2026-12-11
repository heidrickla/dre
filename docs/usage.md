# Running experiments

## How a run works

Every stage is a pure function of what preceded it. No stage reads the network, a random number or a clock. The harness times the run for its metrics, and nothing it measures re-enters the reasoning path.

```mermaid
flowchart TD
    Pack["model pack<br/>ontology, rules, features<br/>geometry, explanations<br/>causal, goals, constraints"]
    Exp["experiment<br/>entities, relationships, sources<br/>evidence, failed reads, given.now"]

    Pack --> Load["load pack and experiment"]
    Exp --> Load
    Load --> State["canonical state"]
    State --> Ev["evidence resolution"]
    Ev --> IH(["InputHash"])
    IH --> Feat["derived features"]
    Feat --> Rules["forward chaining"]
    Rules --> Geo["geometric classification"]
    Geo --> Expl["explanation ranking"]
    Expl --> Plan["planning"]
    Plan --> Out["decision and proof"]
    Out --> DH(["DecisionHash, ProofHash"])
```

Only the manifest is parsed when a pack loads. Every other section is held as bytes and parsed by the stage that owns it.

`InputHash` is taken after evidence resolution and before feature derivation, so the engine's own work is never folded into the description of the problem.

| Hash | Covers | Moves when |
|---|---|---|
| `InputHash` | The state as given | The situation differs |
| `ModelHash` | The bytes of the pack's section files and the manifest's identity fields | The domain description changes |
| `EngineHash` | Engine version and runtime configuration | The engine changes what it accepts, decides or hashes |
| `DecisionHash` | The reasoned state and the plan | The conclusion differs |
| `ProofHash` | The full derivation | The route to the answer changed, even if the answer did not |

## Use

```bash
cargo run --bin dre -- run experiments/diagnosis-002.yaml --why
```

`--why` prints the steps the conclusion rested on and `--proof` prints the whole trace. The other commands:

| Command | Purpose |
|---|---|
| `run` | Run an experiment and report its decision and hashes; `--record` writes a replay record |
| `replay` | Re-run an experiment and verify it against its stored record |
| `explain` | Rank the declared hypotheses against the observed state |
| `survey` | Rank the unknowns by what resolving each would change |
| `counterfactual` | Perturb an input and report what changes |
| `validate` | Check a model pack, optionally against an experiment |
| `benchmark`, `history` | Measure a run and read stored results |
| `engine` | Print the engine version and hash |

```bash
cargo run --bin dre -- explain  experiments/device-cascade-abduction-001.yaml
cargo run --bin dre -- survey   experiments/checkout-layer-diagnosis-001.yaml
cargo run --bin dre -- validate model-packs/checkout-layer-diagnosis
cargo run --bin dre -- replay   experiments/diagnosis-002.yaml
```

## Determinism checks

`EngineHash` covers the engine version, which moves whenever reasoning behavior changes, so a record made under one behavior never verifies against another. The history of those changes is in [docs/decisions.md](decisions.md).

| Check | Where |
|---|---|
| Every experiment against its committed replay record | `experiments/records/`, run by `cargo test --workspace` |
| Randomized input and rule ordering, repeated execution, concurrency, thread-count invariance, round-trip serialization, checkout location | `crates/dre-conformance`, run by `cargo test --workspace` |
| Engine and workload hashes stable across processes | the CI determinism job |
| Machine restart | `tools/restart-conformance.sh` |

Planned work and ruled-out designs are in [docs/roadmap.md](roadmap.md).

## Layout

```text
crates/          engine crates, one per phase
  dre-core         deterministic runtime foundation
  dre-state        canonical state
  dre-model        model pack format
  dre-symbolic     symbolic reasoning and derived features
  dre-evidence     evidence resolution
  dre-geometry     geometric classification
  dre-causal       causal actions
  dre-explain      explanation ranking
  dre-planner      constraints, goals, search
  dre-proof        proof graph
  dre-replay       replay records
  dre-lab          the `dre` CLI
  dre-conformance  determinism conformance suite

model-packs/     reasoning domains, no engine code
experiments/     experiment definitions and committed replay records
benchmarks/      benchmark metric definitions
schemas/         why the checks live in code rather than schema files
tools/           offline helpers, never in a decision path
docs/            plan, roadmap, determinism rules, decisions, verification
```
