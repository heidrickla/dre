# DRE: Deterministic Reasoning Engine

DRE is a reasoning engine that reaches the same conclusion from the same input every time and records the derivation of every step.

It takes a model pack, a set of YAML files describing a domain, and an experiment, a frozen snapshot of what is known about one situation. It produces a decision, a plan and a proof. No language model is involved in the decision path. The decision path has no sampling, no floating point, no clock reading and no hash-map iteration order, so repeated runs give one decision hash and one proof hash.

```text
SameInput + SameModel + SameEngine = SameDecision
```

## Quickstart

Install the `dre` CLI:

```bash
cargo install --locked --git https://github.com/heidrickla/dre dre-lab
```

Run an experiment from a clone of the repository, which holds the model packs and experiments:

```bash
git clone https://github.com/heidrickla/dre && cd dre
dre run experiments/diagnosis-002.yaml --why
```

Expected result, abridged (execution time and peak memory vary by machine; the hashes do not):

```text
Experiment: diagnosis-002

Result:
  machine.condition = degraded [Inferred]
  machine.failure_mode = bearing-wear [Inferred]
  machine.internal_state = — [Unobservable]
  machine.nearest_region = FAILURE_A [Inferred]
  machine.vibration = 810 [Known]

Decision hash: ba8531778e505d2000cc321163843f3b82cac155d8a7a0c50ed6fc3a20beb4c3
Proof hash:    b9a88607e3b10aaf20cfa861daca9f76785b173bafa631d1d72af96e3ccc22b2

Why (the steps this conclusion rested on):
#10 OBSERVED   E020 from vibration-a
#11 OBSERVED   E021 from vibration-b
#12 INPUT      machine.vibration  <- #10 #11
#21 GEOMETRY   FAILURE_A  <- #3 #6 #12
#25 DECISION   FAILURE_A  <- #21 #22 #23

Expectations: PASS
```

`dre replay experiments/diagnosis-002.yaml` re-runs it against its committed record and ends with `Replay: PASS`.

## What it is for

Domains where a decision may have to be defended later against the exact evidence available at the time: diagnosis, safety interlocks, release gating, chain-of-custody and admissibility, incident triage.

- Three-valued logic throughout. A condition is true, false or unknown, and unknown propagates instead of collapsing to false. A rule that cannot be decided does not fire, and the proof records that it was tried. Where sources disagree the engine reports `CONFLICTING`.
- Every conclusion carries its derivation. The proof graph records each rule that fired, what it read and what it wrote. `--why` prints only the steps the answer rested on.
- Any past decision can be re-run exactly. Records commit five hashes to disk, and replay names which one moved if the engine, the model or the input changed.

The engine is domain-agnostic. Everything it knows arrives in a model pack, and packs are data, not code.

## Capabilities

| Capability | What it does |
|---|---|
| Symbolic inference | Forward chaining to a fixed point over three-valued logic, with eight epistemic statuses that distinguish unknown from unobservable, not applicable, stale, invalid and conflicting. A declared value precedence order settles two rules that conclude different values |
| Derived features | Fixed-point arithmetic over properties, with guards, so a pack can compute a margin or a ratio and reason about the result |
| Evidence resolution | Multiple sources per property, each limited by declared reliability, with independence groups so three sensors on one bus count once, and freshness windows |
| Declared traversal | Follow a declared relationship, read a property on what is reached, and collapse the result with a mandatory quantifier: `every`, `some`, `the` or `at_least: N` |
| Geometric classification | Declared spaces and regions, containment and boundary distance over computed axes |
| Planning | BFS, Dijkstra and A* over declared actions toward declared goals, with hard and soft constraints and a per-constraint policy for undecidable inputs |
| Explanation ranking | Declared competing hypotheses scored against the observed state, separately from the planner |
| Active evidence gathering | `survey` re-runs an experiment for each candidate value of every unknown the ontology closes, and reports which single measurement would most change the decision and which cannot change it |
| Counterfactuals | A perturbed input re-run to show what changes |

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

## Requirements

| Need | Version |
|---|---|
| Rust | 1.97.1, pinned in `rust-toolchain.toml`; `rustup` fetches it inside a clone |
| Python 3 | for the offline helpers in `tools/` (line-ending check, pack generators) |
| Platform | Linux; CI runs on a hosted Ubuntu runner. `tools/restart-conformance.sh` needs a Unix shell |

To build and test from a clone:

```bash
cargo build --workspace --release
cargo test --workspace
```

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `dre replay` reports `NOT COMPARABLE` with `Model` among the differences, on a checkout whose files look identical | The checkout converted line endings to CRLF. `ModelHash` covers the raw bytes of a pack | `git config core.autocrlf false`, check the files out again, and confirm with `python3 tools/check-line-endings.py` |
| An experiment fails to load with `unknown field` after a pull | The installed `dre` was built from older source | Install again with the Quickstart command, or `cargo build --release` in the clone |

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

`EngineHash` covers the engine version, which moves whenever reasoning behavior changes, so a record made under one behavior never verifies against another. The history of those changes is in [docs/decisions.md](docs/decisions.md).

| Check | Where |
|---|---|
| Every experiment against its committed replay record | `experiments/records/`, run by `cargo test --workspace` |
| Randomized input and rule ordering, repeated execution, concurrency, thread-count invariance, round-trip serialization, checkout location | `crates/dre-conformance`, run by `cargo test --workspace` |
| Engine and workload hashes stable across processes | the CI determinism job |
| Machine restart | `tools/restart-conformance.sh` |

Planned work and ruled-out designs are in [docs/roadmap.md](docs/roadmap.md).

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

## Documentation

| Document | Contents |
|---|---|
| [docs/mvp-plan.md](docs/mvp-plan.md) | The specification, kept in sync with the code |
| [docs/decisions.md](docs/decisions.md) | Design decisions and their reasoning |
| [docs/determinism.md](docs/determinism.md) | The determinism prohibitions and which are enforced mechanically |
| [docs/verification.md](docs/verification.md) | How to check the guarantees, including checks `cargo test` cannot make |
| [docs/development.md](docs/development.md) | Contributing, build and test practice, and engineering traps with their fixes |
| [docs/roadmap.md](docs/roadmap.md) | Build order, planned work and ruled-out designs |
| [docs/external-pack-brief.md](docs/external-pack-brief.md) | A guide for writing a model pack from scratch |
| [docs/external/](docs/external) | Design analyses of possible extensions |
| [model-packs/README.md](model-packs/README.md) | The model pack format |

## Contributing

See [docs/development.md](docs/development.md) for the checks a change passes and the conventions it follows.

## License

MIT. See [LICENSE](LICENSE).
