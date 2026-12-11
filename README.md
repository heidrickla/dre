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

DRE reads an experiment and its model pack, derives facts from declared rules, and reports the conclusion and the evidence behind it. A replay checks the result and proof against a committed record. See the [command and replay reference](docs/usage.md) for planning, explanation, counterfactuals and benchmarking.

## Documentation

| Document | Contents |
|---|---|
| [docs/usage.md](docs/usage.md) | Commands, run hashes, replay checks and workspace layout |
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
