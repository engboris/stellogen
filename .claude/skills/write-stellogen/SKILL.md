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
5. **A star is reactive by default.** It exists once and is consumed when it fuses. Reactive stars react freely with each other. Whatever is left when nothing more can react is the result, and a star that never reacted simply stays in it.
6. **`*` marks a catalyst.** A catalyst is reusable (a fresh copy per use), passive (it only reacts when a reactive ray comes looking for it), inert toward other catalysts, and dropped from the result. Rules, facts, lookup tables and tests are catalysts. `*{...}` and `*#name` mark every star.
7. **There is no focus.** Nothing needs `@` to execute. The lexer still accepts `@` as a "seed" mark (a reactive star tried first) and two older examples use it, but leave it out of new code.
8. **`!X` is a ground guard.** A ray containing `!X` cannot fuse until that position holds a term without variables. Use it when a ray must wait for its input instead of running backwards.
9. **Nested `exec` chains stages**: `(exec c2 (exec c1 base))`. An `exec` result is reactive, so it feeds the next stage as is.
10. **A file is two programs.** `sgen check` evaluates `spec` definitions and `§`-marked expressions; `sgen run` evaluates the unmarked ones; `(object x ...)` definitions are visible to both. Each phase only sees its own definitions plus the objects.

## Writing Process

1. **Understand the domain** the user wants to encode.
2. **Choose the pattern**: relations and rules, recursive computation, state machines, circuits, proof structures, typed objects.
3. **Read the closest example** listed in examples.md.
4. **Decide the marks first**: what is the data being computed (reactive) and what are the rules computing it (catalysts).
5. **Write incrementally**: data, then rules, then the query, running the file after each step.
6. **Run it.** `sgen eval file.sg` does both phases, check first. Programs can diverge, so run the built binary under a timeout:

   ```bash
   dune build        # or: nix develop -c dune build
   timeout -s KILL 10 ./_build/default/bin/sgen.exe eval file.sg
   ```

   Do not go through `dune exec` here: it wraps the process and defeats `timeout`. `sgen preprocess file.sg` shows the code after macro expansion.
7. **Read the result.** A star that still carries polarised rays did not find a partner: that is how a failed query or a missing rule shows up. There is no error for it.
8. **Pin results down with `==`**, and put assertions that are checks in the check phase with `§`.

## Common Mistakes to Avoid

- **Forgetting `*` on something used more than once.** A reactive rule is consumed by its first use, so a recursion stops after one step and leaves a stuck query plus a partial rule.
- **Marking everything `*`.** Catalysts do not react with each other and are dropped, so the result is `{}`. Something must be reactive: the query or the data.
- **Letting several reactive stars compete for one reactive star.** Only one of them gets it, and which one depends on the order the stars are written in. If a star must serve several partners, make it a catalyst.
- **Assuming variables are shared between stars.** They are local to each star.
- **Wrong polarity.** A rule has one positive head and negative premises; a query is negative; facts are positive. A positive premise in a catalyst rule lets copies feed each other and usually diverges.
- **Thinking in Prolog.** There is no clause order, no cut and no backtracking. Execution is saturation: every possible fusion fires, and a failed branch leaves a stuck star.
- **Writing `#name` inside a term.** A call stands for a whole star or constellation; `[(-run #k X)]` is an error. Use a parametric definition instead.
- **Reading `[a b]` the wrong way.** Inside a term it is a list; at constellation level it is a star of two rays.
- **Crossing phases.** A `spec` or a `§` item cannot be referenced from the run phase, and a plain `def` cannot be referenced from a check. A value that is both checked and used by the run program must be an `object`.
- **Checking an object that is not ground against a recursive test.** `(+nat X)` checked with `::*` against a recursive `nat` test never stops. Checks have no step limit.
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
