# Stellogen Roadmap

**Date:** 2026-12-23
**Status:** Proposal. Replaces `refocusing_plan.md` (removed 2026-12-23; git
history keeps it). What was still valid in that plan is integrated here: its
open items in the phases, its settled decisions in section 10.

**Notes removed with it** (all last present at commit `bf99284`):
`evaluation_and_directions.md` (its positioning is rewritten in 9.1, its
decisions are in section 10), `inspirations_from_other_languages.md` (its
proposals are in section 8, its main finding in section 10),
`ideal_stellogen.md` (superseded by `KERNEL.md`), `tour_design.md` and
`tunes.md` (no open action). The notes that remain are `macro_system.md` and
`meta_kernel.md` (designs still in use) and three whose code becomes
examples in phase 3, after which they can go too: `petri_nets.md`,
`temporal_logic_and_verification.md`, `optional_typing_shen_style.md`.
**Tested against:** `master` at `bf99284` (last commit 2026-08-07), built with
`nix develop -c dune build`.

**Sources read.** The thesis (all chapters except `goi`, `traditions`,
`linearlogic`), the seven notes in `thesis/docs/` (roadmap, applications,
philosophy, logic-everywhere, models of computation, stellar-simplified, the
comparison with Girard's 2026 text), the eleven notes then in `ai/research/`
(the refocusing plan among them),
`KERNEL.md`, `BASICS.md`, `README.md`, the examples and the tests.

**What is verified and what is not.** Every item in section 2 was run on the
build above; the snippets are reproductions. Items marked *(by reading)* were
found in the source and not executed. No literature claim taken from the notes
was checked (the W-method fit, the CSL 2025 overlap, Ragot 2025): read those
before building a paper on them.

---

## 1. Direction

Make Stellogen the **laboratory for "types as tests"**: the place where each
claim of the thesis has a runnable instance, with objects that pass and
objects that are rejected.

This is the role the December roadmap note for transcendental syntax already
gives it ("the implementation as a laboratory", not a product), and it is the
one thing Prolog, Shen, Dedukti and Metamath do not do: they check a
derivation by rules, Stellogen checks an object by interaction with tests.

The applications note names the content precisely. In every domain it looked
at, the same fact appeared: **finite tests guarantee behaviour only inside a
shape that something else enforces.** A file in the laboratory therefore
states five things:

1. the objects;
2. the shape they are assumed to have, and the check that enforces it;
3. the tests;
4. what passing the tests guarantees;
5. whether that guarantee is *proved*, *tested* or *assumed*.

Each such file is one row of the "atlas of adequacy" proposed in the roadmap
note. Stellogen is what makes the rows executable.

### The rule for priorities

1. Fix whatever makes a current claim false.
2. Then turn one claim into a complete, convincing instance.
3. Then widen to more instances.
4. Language features come last, and only when an instance needs one.

The test for any proposed feature: *which row does it fill, or which false
claim does it fix?* If neither, it waits.

### Why the order has to change

The July refocusing plan set a narrow identity: a logic workbench with MLL
as the centrepiece, built as a minimal kernel plus user-space libraries. That
identity and its kernel discipline are kept (section 10). The plan put the
flagship and the `logics/` library *after* the kernel work, on the assumption
that the existing MLL example was sound; section 2.1 shows it is not, which
is what moves the order. The notes written three weeks later (a survey of
other languages, Petri nets, temporal logic, optional typing) pulled toward
breadth: tabling, a membrane, namespaces, stuck-star handlers, a REPL, a
tour. Meanwhile July rewrote the
execution model (07-17), added phases (07-13) and removed `then` (07-25), and
the documentation, the examples and the flagship did not all follow. Section 2
is the result.

---

## 2. Findings that set the order

### 2.1 The flagship MLL check is unsound

`examples/proofnets/mll.sg` ends with a case commented as "does not
typecheck". Uncommented, it passes `sgen check` (exit 0). Reduced:

```stellogen
; one axiom linking the two premises of a tensor: a cycle, not a proof of a ⊗ b
(def p (exec [(+1 X) (+2 X)] { [(-1 X) (+ (var a))] [(-2 X) (+ (var b))] }))
(show (exec #p {[(- (var a)) (- (var b)) (+ (⊗ a b))] [(- (⊗ a b)) ok]}))
; prints: ok
```

Two mechanisms hide incorrectness:

- **Cycles.** When two dual rays end up in the same star, the internal cut
  (`KERNEL.md` 1.6) cancels them silently. In the thesis a cyclic diagram
  unfolds into infinitely many stars (`mll.tex`, "The need for visible
  incorrectness"), which is what makes the test fail.
- **Disconnected components.** The empty star is always dropped
  (`executor.ml`), so a component with no conclusion leaves no trace. The
  thesis keeps empty stars and removes them with an explicit operator.

A wrong linking that is both cyclic and disconnected,
`{[(+ (var a)) (+ (var b))] [(+ (var c)) (+ (var d))]}`, passes all four
tests of `(⊸ (⊗ a b) (⊗ c d))`.

The thesis defines three success criteria for MLL (finite normal form, a
single star, exactly the star of roots). None is implemented; the prelude's
"residue equals `ok`" is laxer than all three.

**Status, 2026-12-25.** The cause was the way the example was written,
not a missing kernel feature. The thesis's interactive execution `Φ ⊢ Ψ`
has a starting star `Ψ` that is also among the duplicable stars `Φ`. With
`exec` computing saturated diagrams (see 2.2), that is written with
today's marks: one reactive starting star, and every star, that one
included, supplied as a catalyst. `mll.sg` is rewritten that way. A cyclic
structure then has infinitely many diagrams and its check fails at the
step limit (`test/errors/mll_cycle.sg`); the cyclic and disconnected
linking above is rejected the same way; the identity and the swap are
accepted. The reduced program above still prints `ok`, because it is
written with every star reactive: the old style is not sound and nothing
prevents writing it. Still open: empty stars are dropped unconditionally,
none of the thesis's three criteria is implemented, and rejection by step
limit is a bounded search, not a proof of non-termination.

### 2.2 Results depend on the order of stars

```stellogen
(show (exec {[(+a X) (l X)] [(-a 1)] [(-a 2)]}))   ; { [(l 1)] [(l 2)] }
(show (exec {[(-a 1)] [(-a 2)] [(+a X) (l X)]}))   ; { [(-a 2)] [(l 1)] }
```

When a reactive ray has several reactive partners, the star that is picked
first is duplicated and its partners are consumed. This contradicts
"constellations are unordered sets" in `CLAUDE.md` and `KERNEL.md`. The
thesis's interactive execution has no reactive-reactive fusion at all (its
interaction space is linear and only meets the reference constellation), so
there is no semantics to fall back on: this one has to be designed.

**Status, 2026-12-25: solved.** `exec` now computes the thesis's abstract
execution restricted by the marks: the saturated diagrams that contain a
reactive star, where a reactive star occurs at most once in a diagram and
a catalyst any number of times. A diagram is saturated when every ray
that had a partner in the constellation as written is linked; a stuck
diagram is not a result. Both programs above print `{ [(l 1)] [(l 2)] }`.
Non-determinism is several diagrams side by side, as in the thesis;
committing to one alternative (the thesis's `pick`) is not implemented.
`KERNEL.md` 1.6 has the definition. A consequence: failed branches no
longer leave stuck stars, so the `kill` stages of `nfa.sg` and `npda.sg`
are gone.

### 2.3 A verdict can be forged, and a check can hang

```stellogen
(spec nat {[(-nat 0) ok] [(-nat (s N)) (+nat N)]})
(object cheat ok)
(::* cheat nat)        ; passes: the object brought its own verdict
(object vague (+nat X))
(::* vague nat)        ; never returns
```

The first is the shape lesson in five lines. The second means any checked
object can hang the checker; there is no step bound.

**Status, 2026-12-25.** The second is fixed: an execution stops after
5000 linking steps (`--max-steps`), and in the check phase that is a
failed item. The first is unchanged.

### 2.4 The documentation disagrees with the code

- `@` is lexed (`src/lexer.ml:101`) and implemented as a **seed** mark: a
  reactive star the executor tries first (`constellation.ml`, `Marked`).
  `examples/lambda/*.sg` use it. `KERNEL.md` 1.1 says `@` is a lexer error.
- The prelude defines `::` as markless (both sides consumed) and `::*` as the
  catalyst variant. `CLAUDE.md` and `KERNEL.md` 4.3 describe `::` as the
  catalyst variant and name the markless one `::lin`, which exists nowhere.
- `.claude/skills/write-stellogen` still teaches the pre-July semantics
  ("without `@` nothing executes", "`*` marks a star consumable"). Both are
  now false, and the skill is a model's main source on the language.
- `CLAUDE.md` points to `examples/syntax.sg`, which no longer exists, and to
  `constellation_eval.ml`, which is gone.
- `KERNEL.md` 3.1 says `#e` embeds in term position as `("#" e')`. Since
  commit `765c5cf` a call inside a term is an error ("misplaced call").
- `examples/naive_nat.sg:12` defines `3` and checks `2`.
- *(by reading)* `nvim/syntax/stellogen.vim` lists dead keywords (`process`,
  `stack`, `chain`, `use-macros`); `test/README.md` lists two of five test
  files.

### 2.5 Examples and tests

- `examples/proofnets/fomll.sg` fails its own assertion at line 66 and is in
  no cram test.
- `test/check.t` runs `sgen check` on seven examples only; the others are
  covered by `sgen run`, which skips every assertion.
- There is no way to assert that something is *rejected*, which is why the
  failing MLL case is a comment and why 2.1 went unnoticed.
- A macro call with the wrong arity falls through silently to a raw term:
  with `(macro (two A B) ...)`, the call `(two a)` is accepted and does
  nothing. For a typing macro this means a mistyped assertion checks nothing.
- Macro expansion has no depth guard: `(macro (loop X) (loop X))` followed by
  `(loop a)` hangs `sgen preprocess`. `KERNEL.md` 2.5 records this as an
  obligation on the user.

---

## 3. Phase 0: make the claims true

Size: small, a few weeks. Nothing else should start before this.

**0.1 Decide how incorrectness becomes visible.** This is the decision 2.1
needs, and it is a semantics decision, not a patch. *Decided 2026-12-25:
as in the thesis, a cycle unfolds into infinitely many diagrams, and the
step limit turns that into a failed check (see the status under 2.1). The
points below on empty stars and on the strict criterion remain.*

- Recommendation: an internal cut must not vanish silently. Either leave the
  star stuck, or replace the cancelled pair by a visible marker. The thesis
  suggests detecting loops as "equations involving exactly the same
  variables" (`mll.tex`, "Finiteness of correctness checking").
- Make the removal of empty stars an explicit observation instead of an
  unconditional step, so "nothing left" and "an empty star left" differ.
- Then implement the thesis's strict criterion (exactly the star of roots) as
  the MLL practice's judgment macro.
- Done when: the commented case in `mll.sg` is an active test that fails for
  the right reason, and the wrong linking of 2.1 is rejected.

**0.2 Decide reactive branching.** *Done 2026-12-25 with option 1, see the
status under 2.2.* Options, in order of preference:

1. make it order-independent (all branches, with a stated rule for who is
   consumed);
2. make the choice explicit, as the thesis's `pick` operator does;
3. keep the behaviour and say so in `KERNEL.md`, dropping the "unordered"
   claim where it does not hold.

Done when: the two programs of 2.2 print the same thing, or the kernel
document says exactly when they may differ.

**0.3 Add a way to assert failure.** A base observation or a cram convention
for "this check must fail". Rejected objects are half of every instance.

**0.4 Repair the drift.**

- Document `@` in `KERNEL.md` as a strategy mark, or remove it.
- Align `::`, `::*` and `::lin` across the prelude, `KERNEL.md` and
  `CLAUDE.md`.
- Fix or delete `fomll.sg`. It is the order-0 fragment of the apodictic
  chapter, not first-order MLL; rename it if it stays.
- Rewrite the `write-stellogen` skill from the current `CLAUDE.md`.
- Correct `KERNEL.md` 3.1 on `#` in term position.
- Fix `naive_nat.sg:12`, the `CLAUDE.md` pointers, the nvim keywords,
  `test/README.md`.

**0.5 Run every example under `sgen eval` in CI,** so both phases are
exercised on every file.

---

## 4. Phase 1: make the checker a judge

Size: small. These are the items the applications note lists under "what
Stellogen would need"; none exists today.

- **Fuel that fails closed.** A step bound on `exec`; running out counts as a
  failed assertion. Fixes the hang of 2.3 and makes divergence observable.
  The executor loop already counts steps.
- **Shape first, then tests.** A standard prelude form that runs a shape
  check the object must be entirely absorbed by, and only then the tests.
  Closes the forged verdict of 2.3. The applications note has a working
  sketch: `§(== (exec #cheat *#nat_shape) {})`.
- **Residue control.** The thesis's concealing operator (drop stars that
  still carry polarised rays) as an observation, and output that separates
  clean results from stuck stars. `states/nfa.sg` does this by hand with a
  `kill` star. Residue is both the main nuisance and the error message, so
  both views are needed.
- **Machine-readable verdicts.** File, line, expected, got, clean stars,
  stuck stars.
- **Macro hardening** (design in `macro_system.md`), in this order:
  1. an arity near-miss diagnostic: a call whose head names a macro but whose
     arity matches no pattern is an error, at any depth;
  2. an expansion depth guard with a proper error, which makes the meta
     language total without an obligation on the user;
  3. a diagnostic for a top-level expression that is neither a kernel form
     nor used (a bare term that does nothing). `mll.sg` writes bare terms as
     illustration at lines 48-65; make it a warning, or turn those into
     comments first.

  The first two close the silent failures of 2.5. The other two pillars of
  that note (bare-symbol aliases, variable freshening) wait: see section 8.
- **Stuck-result diagnostics.** When an `exec` leaves a star that still has
  polarised rays, say why it did not react: no dual ray anywhere, a dual ray
  that fails to unify (and on which subterms), or a ground guard still
  waiting. These are the walls every newcomer hits. (The plan's version of
  this item spoke of "no focused stars"; focus no longer exists.)

Fuel, the shape-first form and the concealing operator each add a trusted
observation or a kernel parameter. They must pass the admission rule of
section 10, and each gets its justification in `KERNEL.md` as it lands.

---

## 5. Phase 2: one complete instance, MLL

Size: medium, one to two months. This is the centrepiece: the only row of the
atlas the thesis proves completely, and the five-minute answer to "what is
Stellogen for".

- **One tutorial file, `logics/mll.sg`**, grown from `proofnets/mll.sg`:
  connectives, a proof accepted, cut elimination run, and three rejected
  non-proofs (cyclic, disconnected, crossed linking), each with the failing
  test shown as the diagnosis.
- **Package it as a system**: notation (fixed-arity macros for writing proof
  structures), checker (the tests), guarantee (the thesis's soundness and
  completeness theorem, cited with its hypotheses). This is the template
  every later file in `logics/` follows.
- **Change the logic.** Swap the success criterion from "exactly the star of
  roots" to "finite normal form" and watch MIX become provable. The thesis
  proves both cases; nothing else can show it running.
- **Invent a connective**, as a supporting demonstration: define one by its
  tests, show what it accepts. It prepares 7.1.
- **Generate tests from a formula.** Switchings are written by hand today,
  and fixed-arity macros cannot enumerate 2^n of them. This is the one
  language-design problem worth the time, because it is the thesis's own
  proposal ("epidictic language as a script language for macros"). Two
  routes: compute the tests in the object language and feed the result to
  `forall`, or extend the macro layer. Prefer the first; it adds nothing to
  the meta kernel if an `exec` result can be read as a galaxy.
- **State the limits in the file**, as the thesis does: tests apply to
  cut-free objects, there are exponentially many of them, duality of atoms is
  not enforced by the tests.
- **Rewrite the README** around this example. It still pitches "esoteric /
  multi-paradigm"; the identity of section 1 is not mentioned anywhere.

---

## 6. Phase 3: widen to more instances

Size: small per item, ongoing. Each file has the five parts of section 1 and
ships accepted and rejected objects.

**Where and how**

- Instances live in a new `logics/` directory, one file per system, each a
  triple of notation, checker and guarantee as in phase 2. `examples/` keeps
  the short demonstrations.
- Codify the file shape in `BASICS.md` and align the examples with it:
  imports, objects, shape check, tests, assertions (accepted and rejected),
  demonstrations, and a header stating the guarantee and its status.
- Prefix the private wiring symbols of a library with its name
  (`acyclic-walk`). Symbols are global; this convention is the whole of
  namespacing for now (section 8).

**First, because a paper hangs on it**

- **Automata with complete test suites.** Automata are already constellations
  (`states/`). Write the W-method suite as tests; the classical completeness
  theorem is then adequacy relative to "at most n states". Both the roadmap
  and applications notes call this the best first paper, and the thesis says
  "no tests for automata have been defined". Check the literature first.
- **Function types by generic tests.** The applications note's observation:
  for objects of pattern depth at most k, the tests `s^i(0)` for i < k and
  `s^k(gen)` are complete for `nat -> nat`. A second, very small row, and the
  clearest illustration of "complete relative to a shape".

**Cheap, because the code is already in the notes**

- The simply typed lambda calculus as a rule library, with the stuck
  derivation as the error message (`optional_typing_shen_style.md`); linear
  types and a scope check over the same terms (applications note).
- Petri nets with marking-as-term (`petri_nets.md`).
- Bounded model checking and lasso search (`temporal_logic_and_verification.md`).
- A tool-call protocol as a type, with the protocol state as residue
  (applications note).
- Classical propositional logic by resolution, which the July plan listed
  for `logics/`. Fusion is Robinson's resolution, so the checker is nearly
  free; the guarantee is refutation completeness.

Re-run all of these before landing them: the notes' "executed" claims predate
the polarity and variable-clash fixes of 07-29.

**Thesis encodings with no example**

- Tile systems (Wang, aTAM, flexible tiles): the thesis's strategy-free
  showcase. Its theorem is about diagrams, so this may need 7.4.
- Tree automata, alternating Turing machines, transducers.
- SAT via circuits (feed both input values, count the `ok` stars).
- The Krivine machine; its simulation proof is open in the thesis.

`circuits.sg` already answers one of the thesis's open problems: ground
guards give the synchronisation the thesis says it lacks. Say so in the file.

---

## 7. Phase 4: use it as an instrument for the theory

These connect to the ten problems of the transcendental-syntax roadmap note.
Stellogen's job in each is to find counter-examples and to give every
definition an executable counterpart.

**7.1 `tonk` as an executable failure of adequacy** (roadmap note, problem 6a).
Write a candidate test set, exhibit the witness of failure. Small, and the
result most likely to reach people outside linear logic.

**7.2 Intuitionistic implication** (problem 2, the credibility test). Encode
the tests of `exp.tex`, run them, find where adequacy breaks. Prerequisite:
reconcile `*` catalysts with the thesis's duplication by unification;
`lambda/lambda.sg` uses the exponential addresses informally and has no
tests.

**7.3 The first shape system: acyclic, therefore terminating.** The thesis
proves that finite acyclic constellations terminate and that "perfect" ones
have a unique result. A checker for acyclicity is the first test of what code
*is* instead of what it *does*, and the enforcement half of section 1.

- The July plan's route, and the one that fits the kernel rule: the checker
  is an ordinary constellation that walks the code as a term, through the
  encoding of `KERNEL.md` part III. The acceptance test stands: a working
  `(in-acyclic Name Body)` macro that defines `Name` and asserts that the
  checker accepts `Body`.
- The splice it needs works today: a macro can use one argument both as code
  and inside a term (`(def Name Body)` next to `(code Body)` prints the
  constellation as data).
- Known obstacle: polarity duality applies at every depth (`KERNEL.md` 1.2),
  so a checker's patterns must write *inverted* polarities to match the rays
  of the code it inspects, and a quoted ray inside a ray makes that ray live.
  A wrapper encoding for quoted rays may be needed; settle this on the
  acyclicity checker before writing a second shape system.
- A built-in `sgen graph` (free rays, branching rays, cycles) is the
  fallback, and useful anyway as an oracle for the user-space checker.

**7.4 A bounded reference executor.** Enumerate the thesis's diagrams up to a
bound. It gives a differential test for `exec` (2.1 and 2.2 would have been
caught), it is what the tile theorem is stated on, and it gives the tracer
something to draw.

**7.5 Sampling the behaviour side.** The language has tests but no
orthogonal: adequacy cannot even be stated. A bounded version (run an object
against generated counter-tests) gives the "tested" status of section 1 a
meaning.

**7.6 Colour-restricted execution.** The thesis's confluence theorem and its
three counter-examples are stated for execution restricted to a set of
colours. Without it they cannot be replayed.

---

## 8. Not now

**Language features proposed in the older notes**

The July survey of other languages (Gamma, Prolog, Smalltalk, Erlang, Scheme;
note removed 2026-12-23) converged on three gaps: a reaction boundary,
something to do about unfinished stars, and namespaces. Its proposals are
recorded here with their status.

- **A membrane** (react to inertia in isolation, export a declared
  interface). The survey rated it the highest-leverage addition; it is also
  a kernel construct. Nested `exec` plus the concealing operator of phase 1
  cover staging and residue containment. Reopen if the phase 3 examples show
  they do not.
- **Unfinished stars.** The survey's framing is adopted: residue is a partial
  proof or an error message, not noise. Of its two mechanisms, the projection
  is phase 1 (residue control); the handler (`?[...]` stars offered only to
  otherwise-unmatched rays) waits.
- **Tabling**: it would remove fuel arguments and duplicate answers, which
  the Petri and model-checking notes both suffer from. Weeks of work in a
  329-line executor, with unclear meaning next to linear stars and guards.
  The first engine-level item to reconsider after phase 3.
- **Literal symbols in macro patterns**: small, and it removes an asymmetry
  with `def`. Do it when a `logics/` notation needs it.
- **`#` splicing inside terms**: decided against in `765c5cf` (a call in a
  term is now an error).
- Dynamic catalysts, constraint solving, fairness, stratified negation,
  ellipsis macros: no client yet.
- **Not to be taken from other languages at all**: Prolog's cut and clause
  order; Gamma's rewriting semantics (section 10); Smalltalk's mutable
  state; Erlang's process addressing, which would break the symmetry of
  fusion; a fixed type theory. Take ergonomics, tooling and boundaries from
  them, never their execution models.
- **Namespaces.** Deferred, as the July plan decided. The survey argued it
  "should just be done" because a collision silently yields extra wrong
  answers; that does not change the facts: no example hits a collision.
  - Meanwhile: the prefix convention of phase 3.
  - If collisions bite: import-time renaming at the meta level,
    `(use "lib.sg" (prefix lib))`, before any change to the object kernel.
  - Reopen when: a real capture bug is reported; several independent
    libraries saturating in one space becomes an idiom; a `logics/` file must
    share an interaction space with arbitrary user code.
- **`quote` for execution results** (`meta_kernel.md`). It would make
  observations user-definable and is one way to get the failure assertion of
  0.3. Its design assumed inert internal polarities; the kernel chose duality
  at every depth, so it must be redone (same obstacle as 7.3). Take the
  cheaper route for 0.3 and revisit `quote` after the first shape system.
- **`eval`** (term to running code): stays removed until it has a first
  client (a tactic or strategy practice) and a written trust story.
- **Bare-symbol aliases and variable freshening** for macros
  (`macro_system.md`): low value until there is more than one small library.
- **A REPL and `(trace expr)`**: useful for showing the system to others,
  after phase 2.
- **The interactive tour**: lessons rot while the semantics change.
- **Extending the exercises**: the exercise set was deleted in July
  (`c5ddcfc`). Rebuild it from the `logics/` files once they exist, not
  before.

**Pitches to drop** (each argued against in your own notes)

- A proof-assistant kernel for mathematics: minimal cores and logics as
  libraries already exist, and tests do not reach second order.
- A runtime, a fast checker, a parallel evaluator.
- "Verification without semantics" as a slogan: the meaning moves to whoever
  writes the tests.
- Prolog emulation; realism for DNA or tile computing beyond one example.

**Theory that is not Stellogen work**: weights on stars, ludics, deep
inference, descriptive complexity. Keep them as thesis horizons.

---

## 9. Outreach, after phase 2

- A tool paper anchored on the MLL instance and the automata row.
- Playground permalinks, so an example can be linked from a paper or a talk.
  *(by reading)* `tracer.ml` already has an HTML formatter the web interface
  never calls.
- A public page with the atlas table and one runnable file per filled cell.
- Success, in order: a newcomer understands the project in five minutes from
  the MLL file; a paper is accepted; someone outside writes a row.

### 9.1 Positioning

Reviewers and users will ask how this differs from what exists. The July
strategy note (`evaluation_and_directions.md`, removed 2026-12-23) answered
"a minimal core, with logics as libraries". The applications note shows that
answer is taken: Metamath, LF, Isabelle/Pure and Dedukti all have small cores
and host several logics. The difference that survives is narrower:

> The others check a **derivation** against rules. Stellogen checks an
> **object** by making it interact with tests, and the tests are objects of
> the same kind.

**Kernel as judge, kernel as physics engine.** This comparison from the July
note still holds and is worth keeping:

- Coq's kernel is a judge. It embodies one logic; "correct" means "the
  kernel accepts".
- Stellogen's kernel is a physics engine. It runs interactions and judges
  nothing; there is no typing judgment in it. Correctness is manufactured
  above it, by checkers written in the language.
- So trust is per system, not global: the executor, the two base
  observations, the system's checker (a readable constellation), and the
  theorem linking that checker to its guarantee.

The last item is the cost, and it must be stated with the claim. Each
library brings an adequacy theorem proved on paper; where the tests are
complete they are exponential in number; they do not reach second order. A
core that needs outside proofs for each library is a component, not a
foundation.

**What to claim, then**

- A checker of *objects*, not of theorems: automata, circuits, protocols,
  proof structures are already constellations, and a test suite with a
  stated shape is a reasonable certificate for them. That is closer to a
  model checker with user-defined specifications than to Coq.
- Incorrect and partial objects are first-class: the failing tests and the
  residue are the diagnosis.
- Adequacy theorems could be mechanised once in an existing proof assistant,
  which would make the chain of trust concrete. Not Stellogen work; a good
  project to offer.

**Neighbours**

| System | What it does | Relation |
|---|---|---|
| Dedukti, LF/Twelf, Metamath | Logics declared in a fixed meta-language; derivations checked | Same "logic as library" promise. They say how to *declare* rules; Stellogen asks what makes tests *adequate*. Complementary: a framework is where an adequacy proof would be mechanised |
| Shen, Typed Racket, Turnstile | Type systems written as libraries of rules | Stellogen does this too, with little machinery and the stuck derivation as error message. It is still a system, moved from the compiler to a file; not the distinctive part |
| Contracts, property-based testing | Programs tested by programs of the same language | Tests without an adequacy statement |
| Realisability, semantic typing (Iris, RustBelt) | A type is the set of programs that behave well | The behaviour side, with no finite checkable half |
| Prolog, Datalog, miniKanren | Unification with a fixed search strategy | Shares unification only. No correspondence with SLD resolution has been established (thesis, conclusion); never frame anything as Prolog emulation. Execution is saturation, closer to Datalog |
| CHR, interaction nets | Multiset rules; local graph rewriting | Nearest relatives as models of computation. A 2025 result (Ragot) is reported to show stellar resolution simulates interaction nets in linear time; the relation to CHR is not worked out |
| Racket | Languages as libraries over one expander | The architectural model for kernel plus user space, not a competitor |

None of the literature in this table was checked for this roadmap. In
particular, read the CSL 2025 paper on linear realisability over nets (an
orthogonality model of MLL with adequacy and completeness) before writing
anything: it is the closest overlap.

---

## 10. Kernel discipline and settled decisions

Carried over from the July plan so they are not argued again from scratch.

**The rules**

- *Kernel rule* (`KERNEL.md`): if a feature can be a macro it is not in the
  kernel; if it cannot and is not essential, it is not in the language.
- *Sorting rule*: anything that computes belongs to the object language; a
  meta form only assembles, runs or compares.
- *Admission rule* (`meta_kernel.md`): a meta form is admitted only if the
  lower strata plus macros cannot express it. New observations cost the most,
  because every one of them is trusted.

**How this roadmap sits with "zero additions to the object kernel"**

The July plan promised none. Two things here touch the kernel, and they
should be named as such:

- Phase 0 *changes* object-kernel semantics (internal cuts, empty stars,
  reactive branching). These are corrections toward the thesis's definitions,
  not new constructs.
- Phase 1 adds to the meta kernel: a fuel parameter and up to three
  observations (failure, concealing, shape-first if it cannot be a macro).
  Apply the admission rule to each; try the macro first.

**Settled**

| Question | Decision | Where recorded |
|---|---|---|
| Is `spec` a macro? | No. It stays a kernel form: fixed-arity macros cannot alias the variadic `def`, and since `57d1ba6` it is also check-phase by classification, so it is no longer a synonym of `def` | `KERNEL.md` 2.1 |
| Internal polarities | Duality at every depth. The notes recommended making them inert; the kernel decided otherwise. Consequence: reified code needs care (7.3) | `KERNEL.md` 1.2 |
| Code-as-term encoding | Documented and normative | `KERNEL.md` part III |
| `~=` and `forall` | Semantics sharpened and justified | `KERNEL.md` 2.3, 4.2 |
| Namespaces | Deferred, with reopening conditions | section 8 |
| `eval` | Removed (commit `3025e62`); returns only with a client | section 8 |
| Variadic macros | Removed; the macro layer is spelling, not evaluation | `KERNEL.md` 2.5 |
| Typing as user-defined judgment macros over `==`, `~=`, `forall` | Correct as designed. A practice's checking macro declares its own success criterion; trust cannot be tests all the way down, so it bottoms out in the base observations. A primitive `::` would bake in one criterion | `KERNEL.md` part IV |
| One syntax or two languages | One s-expression syntax for both the object language and the meta glue. A separate surface language would make logics compiler forks instead of libraries | — |
| Surface syntax | S-expressions stay; no "natural" syntax at kernel level | — |

**A known boundary: resolution is not multiset rewriting**

Stellogen is chemical in its execution discipline (a multiset of stars,
local reactions, run to inertia) and the vocabulary says so (reactive,
catalyst). But a reaction *merges* two stars and cancels a dual pair; it does
not remove some molecules and insert others. A rule that re-emits into the
species it consumes, `*[(-n X) (-n Y) (+n X) ...]`, eats itself: after the
first fusion the produced `(+n X)` and the pending `(-n Y)` sit in one star
and the internal cut cancels them. The survey of other languages hit this
with Gamma's `max`, and the Petri-net note hit it again with tokens as
stars (its working encoding keeps the marking as one term). Re-run on the
current build: the `max` rule over three numbers leaves three stuck `-geq`
stars and no maximum.

Consequences: do not promise the examples of the chemical-programming
literature (max, sort, sieve), and note that the internal cut is at the root
of this as it is of 2.1. The decision of 0.1 should be checked against both.

---

## 11. Decisions that are yours

| Decision | Recommendation |
|---|---|
| How incorrectness becomes visible (0.1) | Internal cuts leave a trace; dropping empty stars becomes an explicit observation |
| Reactive branching (0.2) | Order-independent if a clean rule exists, otherwise an explicit choice operator |
| What `@` is (0.4) | Keep it and document it as the thesis's "initial star" strategy |
| Which variant the bare `::` names (0.4) | The catalyst one, as the documentation says; rename the markless one `::lin` |
| Where test generation lives (phase 2) | In the object language, read back through `forall` |
| Identity sentence for the README | "A laboratory where a type is a set of tests, and every claim comes with objects that pass and objects that fail" |
