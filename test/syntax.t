Test syntax - basic syntax tests
==================================

Reactive rule consumption test:
  $ sgen run syntax/linear.sg

Relational recursion test:
  $ sgen run syntax/relational.sg

Records test:
  $ sgen run syntax/records.sg

Multi-star def test:
  $ sgen run syntax/multistar_def.sg

Galaxy and forall test:
  $ sgen run syntax/galaxy.sg
  [(-check a) ok]
  [(-check b) ok]

Match (~=) is polarity-blind structural unifiability:
  $ sgen run syntax/match.sg

Variable renaming (same-named locals in fused stars stay distinct):
  $ sgen run syntax/var_renaming.sg
  [(o1 5) (o2 7)]

Variable identity is the (name, index) pair, not its printed form:
  $ sgen run syntax/var_index_collision.sg
  [(out a) (h V1) (h V2) (h V3) (h V4) (h V5) (h V6) (h V7) (h V8) (h V9) (h X)]

The empty list prints as [], not as its internal encoding:
  $ sgen run syntax/lists.sg
  (c [x b] [] [a])
  [ok (out [])]
  (c [a b c] [a|X])

String literals print quoted, and escape sequences work:
  $ sgen run syntax/strings.sg
  "hello"
  [(f "x") "y"]
  "a \"quoted\" one"
  "tab:\there"
  "backslash:\\"

Polarity is read off a symbol, never off string contents or a bare +/-:
  $ sgen run syntax/polarity_of_symbols.sg
  { ["+a" ok] ["-a" no] }
  ""
  { [(result X + Y = R) one] [(result a - b = c) two] }
  [(result X + Y = R) (result 1 + 2 = 3)]
  [one two]

Star order does not change the result of exec:
  $ sgen run syntax/order.sg
  { [left] [right] }
  { [left] [right] }
  { [left] [right] }
  {}
  {}
  {}
  {}
  {}
  {}

Only saturated diagrams are results:
  $ sgen run syntax/saturation.sg
  (r 1)
  {}
  {}
  {}
  (pair 1 1)
  [(-nothing 1) (r 1)]
  {}
  {}
