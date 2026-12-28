# Canonical Stellogen Examples

Read the closest file before writing code. Paths are relative to the
repository root. All of them pass `sgen eval` unless noted.

## First steps

- **`examples/hello.sg`**: one fusion between a positive and a negative ray.
- **`examples/macros.sg`**: macros as textual rewrites, macros calling macros, a macro expanding to a declaration.
- **`test/syntax/*.sg`**: one small file per feature (lists, strings, records, galaxies and `forall`, `~=`, definitions with several stars, reactive rules used once, saturation, star order).

## Relations and rules

- **`examples/relational/arithmetic.sg`**: addition and subtraction on unary numbers as catalyst rules, with parametric queries that run forwards and backwards.
- **`examples/relational/joins.sg`**: facts as a catalyst, a query with several negative rays (a join), a rule with one positive head.
- **`examples/relational/constraints.sg`**: `|| (!= X Y)` to drop bindings that make two variables equal.

## State machines

- **`examples/states/nfa.sg`**: non-deterministic finite automaton. Parametric definitions for the transition table, input words typed with `spec` and `::*`. A run that does not accept is a stuck diagram and leaves nothing.
- **`examples/states/npda.sg`**: pushdown automaton: the same with one stack in the configuration.
- **`examples/states/turing.sg`**: Turing machine, the tape as two lists around the head.

## Circuits and bits

- **`examples/circuits.sg`**: boolean circuits as nets of reactive gates, truth tables as catalysts, `!X` guards so that a gate waits for its inputs.
- **`examples/binary4.sg`**: 4-bit numbers as constellations of bit facts, bitwise functions built from parametric definitions and staged `exec`, checked with `::`.

## Types as tests

- **`examples/naive_nat.sg`**: natural numbers typed by a recursive test, with `::*`.
- **`examples/sumtypes.sg`**: a type as a table of cases (experimental).
- **`examples/milkyway/prelude.sg`**: the two type assertions. `::` runs tested and test as reactive stars, `::*` puts the test under `*`. Both hide a `§`, so every call site is a check-phase item.

## Proof structures and lambda calculus

- **`examples/proofnets/mll.sg`**: multiplicative linear logic proof structures. Axioms as binary positive stars, cuts as binary negative stars, addresses `[l|X]` and `[r|X]` under tensor and par, cut elimination as a path from one starting axiom through the structure taken as rules, typing by one test per switching with adapters and `::`, each test with one starting star.
- **`examples/lambda/linear_lambda.sg`**: linear lambda terms through their translation to proof structures; the linear arrow as a `spec` with two switchings.
- **`examples/lambda/lambda.sg`**: the non-linear case, with an extra variable as a copy identifier.
- **`examples/proofnets/mall.sg`**: additives with `|| (slice ...)` constraints and a cut used as a rule (experimental).
- **`examples/proofnets/fomll.sg`**: axioms and cuts without connectives. Its typing section currently **fails its own assertion** under `sgen eval`; do not copy it.

The two lambda examples still write `@#out`. The mark is not needed: with `#out` they print the same result.
