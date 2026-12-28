# Stellogen Core Patterns & Mechanics

Every `stellogen` block in this file is a complete program that passes
`sgen eval`. Blocks that import the prelude assume the file sits in
`examples/`.

## Syntax Quick Reference

```text
; Comments run to the end of the line

; Terms
X Y Result         ; Variables (uppercase start, local to each star)
_                  ; Anonymous variable
a bob 0            ; Constants (lowercase or digits)
(f X a)            ; Function application
(+f X)             ; Positive ray (provides)
(-f X)             ; Negative ray (requests)
(f X)              ; Neutral ray (does not interact)
!X                 ; Ground guard: the ray waits until X is ground

; Structures
[ray1 ray2 ...]    ; Star, reactive by default
{ star1 star2 }    ; Constellation
*[...]             ; Catalyst star: reusable, passive, dropped from the result
*{...}             ; Every star of the constellation is a catalyst
[rays || (!= X Y)] ; Star with an inequality constraint

; Definitions and calls
(def name value)          ; Definition (run phase unless marked with §)
(def name star1 star2)    ; Several stars: one constellation, braces optional
(def (name A B) value)    ; Parametric definition
(object name value)       ; Definition visible to both phases
(spec name value)         ; Definition in the check phase only
(spec name {t1} {t2})     ; Several constellations: a galaxy (one test each)
#name                     ; Call
#(name a b)               ; Call of a parametric definition
*#name                    ; Call, marked as a catalyst

; Execution
(exec c1 c2 ...)          ; All arguments interact until nothing can react
(exec c2 (exec c1 base))  ; Stages: nest them

; Observations
(show expr)               ; Display
(== e1 e2)                ; Assert equality (ignores the * mark)
(~= r1 r2)                ; Assert unifiability (ignores polarity and guards)
(forall G X body)         ; Evaluate body once per member of galaxy G

; Lists (inside a term only)
[a b c]                   ; (%cons a (%cons b (%cons c %nil)))
[a|Tail]                  ; Head and tail
[]                        ; Empty list

; Phases
§expr                     ; Top-level expression in the check phase

; Macros (fixed arity; a name may have several arities)
(macro (name A B) expansion)

; Imports (path relative to the importing file)
(use "path.sg")
```

## Fundamental Mechanics

### Star fusion

When two stars have **compatible rays** (opposite polarity, unifiable
terms):

1. the two rays disappear;
2. the unifying substitution applies to the remaining rays of both stars;
3. the two stars merge into one.

```stellogen
(def greeter [(+hello X) (hello X)])
(show (exec #greeter [(-hello world)]))   ; (hello world)
```

### Reactive stars and catalysts

- **Reactive** (no mark): used at most once in a given interaction, and
  where every interaction starts. This is what is being computed: the
  data, the query, the starting point of a path.
- **Catalyst** (`*`): copied fresh at each use, does nothing on its own,
  and is not part of the result. This is how it is computed: rules,
  facts, tables, tests.

```stellogen
(def add {
  [(+add 0 Y Y)]
  [(-add X Y Z) (+add (s X) Y (s Z))]})
(def query [(-add (s (s 0)) (s (s 0)) R) R])

; add is a catalyst: each recursive step takes a fresh copy of the rule
(show (exec *#add #query))                ; (s (s (s (s 0))))
(== (exec *#add #query) (s (s (s (s 0)))))
```

Without the `*`, the rule can be used once: the computation is stuck after
one step and the result is `{}`. With `*` on both, nothing starts and the
result is `{}` too.

### What execution does

- A **diagram** plugs stars together from a reactive star: each ray is
  linked to a dual ray of another reactive star, of a fresh copy of a
  catalyst, or of the diagram itself. A reactive star appears at most
  once in a diagram.
- A ray is **bound** when some ray of the constellation as written could
  be linked to it, and **free** otherwise.
- A diagram is **saturated** when all its bound rays are linked. The
  result is one star per saturated diagram, made of its free rays.
- A diagram that cannot go on and still has a bound ray is **stuck**: it
  leaves nothing. `sgen trace` shows it being dropped.
- When a ray has several partners there are several diagrams, all in the
  result. The order of stars and rays does not matter.
- A constellation without catalysts always terminates. With catalysts
  there may be infinitely many diagrams: execution stops with an error
  after 5000 linking steps (`--max-steps N`).

```stellogen
; branching over a catalyst: one result per fact
(show (exec *{[(+n 1)] [(+n 2)]} [(-n X) (got X)]))
; { [(got 1)] [(got 2)] }

; a ray that no fact could ever match is free: it stays
(show (exec *[(+parent tom bob)] [(-parent ann Z) (result Z)]))
; [(-parent ann Z) (result Z)]

; a join that fails is stuck: nothing is left
(show (exec *{[(+a 1)] [(+b 2)]} [(-a X) (-b X) (r X)]))
; {}

; no free ray: the empty constellation
(== (exec [(+f a)] [(-f a)]) {})

; two stars wanting the same reactive star: one diagram each
(show (exec { [(+tok)] [(-tok) left] [(-tok) right] }))
; { [left] [right] }

; a reactive star serves one request, a catalyst serves both
(show (exec [(-f X) (-f Y) (pair X Y)] [(+f a)]))    ; {}
(show (exec [(-f X) (-f Y) (pair X Y)] *[(+f a)]))   ; (pair a a)
```

### Ground guards

`!X` blocks its ray until the guarded position is ground. A gate can then
wait for its inputs instead of querying its truth table relationally.

```stellogen
(def table *{ [(+not 1 0)] [(+not 0 1)] })

; the lookup waits until X has a value
(def gate [(-in X) (-not !X R) (out R)])

(== (exec #gate (+in 1) #table) (out 0))
```

### Stages

```stellogen
(def s0 (+n0 0))
(def s1 (exec [(-n0 X) (+n1 (s X))] #s0))
(def s2 (exec [(-n1 X) (+n2 (s X))] #s1))
(== #s2 (+n2 (s (s 0))))
```

Naming the steps is only for readability; `(exec c2 (exec c1 base))` is
the same thing.

### Phases

```stellogen
(object add {
  [(+add 0 Y Y)]
  [(-add X Y Z) (+add (s X) Y (s Z))]})

; check phase: skipped by sgen run
(spec nat {
  [(-nat 0) ok]
  [(-nat (s N)) (+nat N)]})
§(== (exec *#add [(-add (s 0) (s 0) R) R]) (s (s 0)))

; run phase: skipped by sgen check
(show (exec *#add [(-add (s (s 0)) (s (s 0)) R) R]))
```

| kind | `sgen check` | `sgen run` |
|---|---|---|
| `(object x ...)` | visible | visible |
| `(spec x ...)` | evaluated | skipped |
| `§expr` | evaluated | skipped |
| unmarked expression | skipped | evaluated |

`sgen eval` runs the check phase, then the run phase if it passed.

### Macros

A macro is a textual rewrite done before anything is evaluated. The
pattern has a fixed number of variables; a name may have several patterns
with different arities.

```stellogen
(macro (double X) (add X X))
(macro (triple X) (add X (double X)))
(show (triple 5))                         ; (add 5 (add 5 5))

; a macro can expand to a whole declaration
(macro (deftype Name Body) (def Name Body))
(deftype unit [-unit ok])
(show #unit)
```

Calling a macro with a number of arguments none of its patterns takes is
an error. So is a macro whose expansion keeps reaching itself.

## Paradigm Patterns

### Pattern: facts, rules and queries

Facts are positive rays. A rule has **one positive head** and negative
premises. A query is a reactive star with negative rays. Facts and rules
are catalysts.

```stellogen
(def facts {
  [(+parent tom bob)]
  [(+parent bob ann)]})

(def rules {
  [(+grandparent X Z) (-parent X Y) (-parent Y Z)]})

(show (exec *#facts *#rules [(-grandparent tom Z) (result Z)]))
; (result ann)

; a join needs no rule: several negative rays in the query
(show (exec *#facts [(-parent tom Y) (-parent Y Z) (grandchild Z)]))
; (grandchild ann)
```

A relation that recurses with no argument getting more concrete (graph
reachability with a free endpoint, for instance) does not terminate under
saturation.

### Pattern: inequality constraints

```stellogen
(def numbers { [(+num 1)] [(+num 2)] [(+num 3)] })

; every ordered pair of distinct numbers
(show (exec *#numbers [(-num X) (-num Y) (pair X Y) || (!= X Y)]))
```

### Pattern: recursive computation

Base case positive, recursive case from negative to positive, the whole
set a catalyst. Relations run in any direction because unification does
not care which argument is the output.

```stellogen
(def add {
  [(+add 0 Y Y)]
  [(-add X Y Z) (+add (s X) Y (s Z))]})

(def (add_query X Y R) [(-add X Y R) (result X + Y = R)])

(show (exec *#add #(add_query (s (s 0)) (s (s 0)) R)))   ; 2 + 2 = ?
(show (exec *#add #(add_query (s (s 0)) R (s (s (s (s 0)))))))  ; 2 + ? = 4
```

### Pattern: state machines

A configuration is one reactive star; each transition consumes it (`-`)
and produces the next one (`+`). The input is a cons list. The machine is
a catalyst.

```stellogen
(def (initial Q) [(-i W) (+a W Q)])
(def (accept Q) [(-a [] Q) accept])
(def (if read C on Q1 then Q2) [(-a [C|W] Q1) (+a W Q2)])

; automaton accepting words ending with 00
(def a {
  #(initial q0)
  #(accept q2)
  #(if read 0 on q0 then q0)
  #(if read 0 on q0 then q1)
  #(if read 1 on q0 then q0)
  #(if read 0 on q1 then q2)})

; a run that does not reach acceptance is a stuck diagram: it leaves
; nothing, so no cleanup stage is needed
(show (exec (+i [0 0 0]) *#a))   ; accept
(show (exec (+i [0 1 0]) *#a))   ; {}
```

More stacks in the configuration give stronger machines:

| Configuration | Model | Example |
|---|---|---|
| `(a Word State)` | finite automaton | `examples/states/nfa.sg` |
| `(a Word Stack State)` | pushdown automaton | `examples/states/npda.sg` |
| `(m State Left Head Right)` | Turing machine | `examples/states/turing.sg` |

Push is `[D|S]` on the output side, pop is `[D|S]` on the input side.

### Pattern: circuits

A circuit is a net of reactive gates: each gate fires once, each wire is
a pair of dual rays. The truth tables are catalysts and every lookup is
guarded.

```stellogen
(def semantics {
  [(+not 1 0)] [(+not 0 1)]
  [(+and 1 V V)] [(+and 0 V 0)]})

; (and A (not A)), constant 0
(def contradiction {
  [(-c0 X) (+c1 X) (+c2 X)]
  [(-c1 X) (-not !X R) (+c3 R)]
  [(-c3 X) (-c2 Y) (-and !X !Y R) (+c4 R)]
  [(-c4 R) R]})

(== (exec #contradiction (+c0 1) *#semantics) 0)
(== (exec #contradiction (+c0 0) *#semantics) 0)
```

### Pattern: records

A record is a constellation of fields; access is a query against it.

```stellogen
(def point {
  [(+field x) 1]
  [(+field y) 2]})

(def (get G F) (exec *#G [(-field F)]))

(== #(get point y) 2)
```

### Pattern: types as tests

A type is a set of tests. An object has the type when its interaction
with each test leaves exactly `ok`. The judgment is a user macro; the
prelude provides `::*` (test as a catalyst) and `::` (no mark added: the
tested constellation and each test carry their own).

```stellogen
(use "milkyway/prelude.sg")

(spec nat {
  [(-nat 0) ok]
  [(-nat (s N)) (+nat N)]})

(object two (+nat (s (s 0))))
(::* two nat)

; a table of cases: one constellation, braces optional
(spec direction [-north ok] [-south ok] [-west ok] [-east ok])
(object n +north)
(::* n direction)

; the run program uses the checked object
(show (exec #two [(-nat X) (+nat (s X))]))
```

Several constellations after the name make a **galaxy**: the object must
pass each of them separately. Several bare stars make one constellation.

When a check fails, `sgen check` prints the expected and the actual
result and exits with a non-zero status. A check with infinitely many
diagrams fails at the step limit: keep tested objects ground when the
test is recursive.

### Pattern: proof structures (MLL)

`examples/proofnets/mll.sg` is the reference; read it before writing one.

- An **axiom** is a binary positive star linking two addresses:
  `[(+1 X) (+2 X)]`.
- Under a connective, an atom is addressed by its path from the
  conclusion: `[l|X]` for the left premise, `[r|X]` for the right one.
- A **cut** is a binary negative star: `[(-7 X) (-8 X)]`.
- **Cut elimination is a path through the structure.** The path starts
  from one axiom (the reactive star) and every star of the structure,
  that axiom included, is a rule (a catalyst): a cut star is used once
  per pair of premises.

```stellogen
; axiom above a par, two axioms around a tensor, and a cut between them
(def start [(+3 X) (+(⊗ 4 5) [l|X])])

(def x {
  [(+(⅋ 1 2) [l|X]) (+(⅋ 1 2) [r|X])]
  #start
  [(+(⊗ 4 5) [r|X]) (+6 X)]
  [(-(⅋ 1 2) X) (-(⊗ 4 5) X)]})

(~= (exec #start *#x) [(+3 X) (+6 X)])
```

Typing a structure follows three steps, all in that file: a `spec` with
one test per switching, an **adapter** that renames the structure's
addresses to the variables the tests use, and `::` on the adapted
structure. Marks follow the same reading: in each test the star holding
`ok` is the starting star (written once unmarked and once under `*`),
every other star of the test is a catalyst, and the tested structure is
a catalyst. A structure with a cycle then has infinitely many diagrams
and its check fails at the step limit (`test/errors/mll_cycle.sg`).

### Pattern: linear lambda calculus

`examples/lambda/linear_lambda.sg` encodes lambda terms as proof
structures: a variable is an axiom, an abstraction is a par binding it,
an application is a cut between the function and a tensor of argument
and output.

```stellogen
; identity function \x -> x: one axiom above a par
(def id [(+id [l|X]) (+id [r|X])])

; a variable x used as the argument
(def x_arg [(x X) (+arg [l X])])

(def cut [(-id X) (-arg X)])
(def out [(+arg [r|X]) (out X)])

; application (id x)
(show (exec *#id *#x_arg *#cut #out))
```

## Cleaning Results

Stuck diagrams are dropped by `exec`, so a failed branch needs no
cleanup. What can remain is a **free** polarised ray: one that no ray of
the constellation could match. To remove such rays deliberately, add a
last stage:

- `(def kill (-a _ _))` is a star that absorbs any `+a` ray of that
  arity;
- `(exec (exec ...) *#kill)` applies it to the result of the computation.

## Debugging

- **Polarised ray in the result**: no ray of the constellation could
  match it. Check the name, the polarity, the arity and the constants.
- **`{}` when a result was expected**: every diagram got stuck, or
  everything is a catalyst. Run `sgen trace file.sg`: each dropped
  diagram is printed with the ray left unlinked. Usual causes: a rule
  missing its `*`, a join that fails, a `!X` guard that never becomes
  ground.
- **`execution did not finish within N steps`**: infinitely many
  diagrams. A recursion with no base case reached, or a path going round
  a cycle.
- **No output and no end**: a catalyst keeps feeding the computation. Look
  for a rule with a positive premise, or a query that is not ground enough
  for a recursive rule.
- Use `(show ...)` on intermediate stages, and `sgen preprocess` when a
  macro is involved.
