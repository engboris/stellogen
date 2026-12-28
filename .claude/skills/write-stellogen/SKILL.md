---
name: write-stellogen
description: Write Stellogen (.sg) programs. Triggers when asked to write, generate, or create Stellogen code, constellations, or stellar resolution programs.
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# Write Stellogen Code

You are writing code in **Stellogen**, an experimental language based on **stellar resolution** (term unification with polarities). Before writing any code, read the reference materials:

1. [patterns.md](patterns.md): syntax, mechanics and patterns, each with code that runs
2. [examples.md](examples.md): index of the canonical examples (read the actual `.sg` files it points to)

The language changes often. When this skill and the repository disagree, the repository wins: `BASICS.md` (mechanics), `KERNEL.md` (specification), `CLAUDE.md` (guide) and the files under `examples/` and `test/syntax/`.

## Key Principles

1. **Everything is a term.** Variables are uppercase (`X`, `Y`), constants and function symbols are lowercase or digits (`f`, `add`, `0`). `_` is an anonymous variable.
2. **Polarity drives interaction.** `+` provides, `-` requests, no sign is neutral. Two rays fuse when they have opposite polarities and their terms unify.
3. **Stars are blocks of rays** in `[...]`. Variables are **local** to each star.
4. **Constellations are groups of stars** in `{...}`. They are meant as unordered sets.
5. **A star is reactive by default.** It is what is being computed: it is used at most once in a given interaction, and every interaction starts from a reactive star.
6. **`*` marks a catalyst.** A catalyst is a rule: reusable (a fresh copy per use), passive (an interaction started from a reactive star has to reach it) and not part of the result. Rules, facts, lookup tables and tests are catalysts. `*{...}` and `*#name` mark every star.
7. **`exec` computes the saturated diagrams.** A diagram is one way of plugging stars together from a reactive star. It is a result only if every ray that had a possible partner in the constellation got linked. The result is one star per such diagram, made of its free rays; a diagram that gets stuck leaves nothing. The order of stars and rays does not matter.
8. **The starting point is the reactive star.** Nothing needs `@` to execute. The lexer still accepts `@` as a "seed" mark, which only moves a star's results to the front, and two older examples use it; leave it out of new code.
9. **`!X` is a ground guard.** A ray containing `!X` cannot fuse until that position holds a term without variables. Use it when a ray must wait for its input instead of running backwards.
10. **Nested `exec` chains stages**: `(exec c2 (exec c1 base))`. An `exec` result is reactive, so it feeds the next stage as is.
11. **A file is two programs.** `sgen check` evaluates `spec` definitions and `§`-marked expressions; `sgen run` evaluates the unmarked ones; `(object x ...)` definitions are visible to both. Each phase only sees its own definitions plus the objects.

## Writing Process

1. **Understand the domain** the user wants to encode.
2. **Choose the pattern**: relations and rules, recursive computation, state machines, circuits, proof structures, typed objects.
3. **Read the closest example** listed in examples.md.
4. **Decide the marks first**: what is the data being computed (reactive) and what are the rules computing it (catalysts).
5. **Write incrementally**: data, then rules, then the query, running the file after each step.
6. **Run it.** `sgen eval file.sg` does both phases, check first. An execution that takes more than 5000 linking steps stops with an error (`--max-steps N` changes the limit), but a single step can still be slow, so run the built binary under a timeout:

   ```bash
   dune build        # or: nix develop -c dune build
   timeout -s KILL 10 ./_build/default/bin/sgen.exe eval file.sg
   ```

   Do not go through `dune exec` here: it wraps the process and defeats `timeout`. `sgen preprocess file.sg` shows the code after macro expansion.
7. **Read the result.** `{}` where a result was expected means every diagram got stuck: `sgen trace file.sg` prints each dropped diagram with the ray that was left unlinked. A polarised ray that is still in a result had no possible partner anywhere in the constellation (a wrong name, arity or constant).
8. **Pin results down with `==`**, and put assertions that are checks in the check phase with `§`.

## Common Mistakes to Avoid

- **Forgetting `*` on something used more than once.** A reactive rule can be used once, so a recursion is stuck after one step and the result is `{}`.
- **Marking everything `*`.** Catalysts do nothing on their own, so the result is `{}`. Something must be reactive: the query or the data.
- **Expecting one winner when several reactive stars want the same star.** Each of them gets it, in its own diagram: `{ [(+tok)] [(-tok) left] [(-tok) right] }` gives `{ [left] [right] }`. Execution never commits to one alternative.
- **Leaving the starting star out of the rules when a path can come back to it.** For proof structures write `(exec #start *#structure)` with `#start` one of the stars of `#structure`; otherwise a cyclic structure is accepted.
- **Assuming variables are shared between stars.** They are local to each star.
- **Wrong polarity.** A rule has one positive head and negative premises; a query is negative; facts are positive. A positive premise in a catalyst rule lets copies feed each other and usually diverges.
- **Thinking in Prolog.** There is no clause order, no cut and no backtracking. Execution gives every saturated diagram at once, and a failed branch leaves nothing.
- **Writing `#name` inside a term.** A call stands for a whole star or constellation; `[(-run #k X)]` is an error. Use a parametric definition instead.
- **Reading `[a b]` the wrong way.** Inside a term it is a list; at constellation level it is a star of two rays.
- **Crossing phases.** A `spec` or a `§` item cannot be referenced from the run phase, and a plain `def` cannot be referenced from a check. A value that is both checked and used by the run program must be an `object`.
- **Checking an object that is not ground against a recursive test.** `(+nat X)` checked with `::*` against a recursive `nat` test has infinitely many diagrams: the check fails at the step limit.
- **Calling a macro with the wrong number of arguments.** It is an error that names the arities the macro is defined for. Macros have fixed arity and no variadic patterns.

## Parametric Definitions

A definition's name can be a term with variables; a call substitutes them:

```stellogen
(def (if read C on Q1 then Q2) [(-a [C|W] Q1) (+a W Q2)])
(def (accept Q) [(-a [] Q) accept])

(show #(if read 0 on q0 then q1))
```

This is how the state-machine examples get readable transition tables.

## When Using the Prelude

Import it with a path **relative to the file being written**:

```stellogen
(use "milkyway/prelude.sg")
```

It defines two type assertions. Both run the tested object against each test of the type separately and require the result to be exactly `ok`. Both hide a `§`, so every call lands in the check phase.

- `(::* x t)`: the test is a catalyst, consulted as often as needed. Use it when the test is recursive or is a table of cases (`nat`, words over an alphabet, sum types).
- `(:: x t)`: test and tested are both reactive and must consume each other exactly. Use it when the test must be used up, as in the proof-net examples.

Consequences when writing code:

- Define types with `spec`. It is check-phase on its own; no `§` needed.
- A value that is type-checked and also used by the run program must be an `object`.
- Place each assertion right after the definition it checks.

## Output

Write clean, commented Stellogen code. Use `;` comments to explain the structure. Group related definitions together. Run the file before presenting it, and say what it printed.

If $ARGUMENTS is provided, treat it as the description of what to write.
