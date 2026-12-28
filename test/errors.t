Error Messages Test Suite
=========================

This test suite verifies that syntax errors produce proper error messages
with correct location information (file:line:column).

Lexer Errors
------------

Test unterminated string literal:
  $ sgen run errors/unterminated_string.sg
  error: Unterminated string literal
    --> errors/unterminated_string.sg:2:24
  
      2 | (def test "unterminated
        |                        ^
  
  
  found 1 error(s)
  [1]

Test that internal %-names cannot be forged:
  $ sgen run errors/reserved_percent.sg
  error: '%' starts an internal name and is reserved
    --> errors/reserved_percent.sg:2:19
  
      2 | (show (exec [(-f (%! X)) (out X)] [(+f a)]))
        |                   ^
  
  
  found 1 error(s)
  [1]

Test unknown escape sequence:
  $ sgen run errors/unknown_escape.sg
  error: Unknown escape sequence '\x'
    --> errors/unknown_escape.sg:2:18
  
      2 | (def test "hello\xworld")
        |                  ^
  
  
  found 1 error(s)
  [1]

Test invalid escape sequence:
  $ sgen run errors/invalid_string_char.sg
  error: Unknown escape sequence '\q'
    --> errors/invalid_string_char.sg:2:18
  
      2 | (def test "valid\qinvalid")
        |                  ^
  
  
  found 1 error(s)
  [1]

Delimiter Matching Errors
-------------------------

Test mismatched parenthesis and bracket:
  $ sgen run errors/mismatched_paren.sg
  error: No opening delimiter for ']'.
    --> errors/mismatched_paren.sg:2:20
  
      2 | (def test (foo bar]
        |                    ^
  
  
  found 1 error(s)
  [1]

Test mismatched bracket and brace:
  $ sgen run errors/mismatched_bracket.sg
  error: No opening delimiter for '}'.
    --> errors/mismatched_bracket.sg:2:20
  
      2 | (def test [foo bar})
        |                    ^
  
  
  found 1 error(s)
  [1]

Test unclosed parenthesis:
  $ sgen run errors/unclosed_paren.sg
  error: unclosed delimiter '('
    --> errors/unclosed_paren.sg:2:20
  
      2 | (def test (foo bar)
        |                    ^
  
  
    hint: add the missing closing delimiter
  
  found 1 error(s)
  [1]

Declaration Errors
------------------

Test that any expression is now valid as a term (unified design):
  $ sgen run errors/invalid_declaration.sg

Test that a call inside a term is rejected:
  $ sgen run errors/call_in_term.sg
  error: misplaced call '#k'
    --> errors/call_in_term.sg:3:7
  
      3 | (show [(-run #k idle T)])
        |       ^
    hint: A call is resolved when the program runs, so it cannot be part of a term.
  
  [1]


Fail-Fast on Multiple Errors
-----------------------------

Test multiple errors (reports first error only, no recovery):
  $ sgen run errors/multiple_errors.sg
  error: Unterminated string literal
    --> errors/multiple_errors.sg:4:1
  
  
  found 1 error(s)
  [1]


Macro Errors
------------

Test macro call with an arity no pattern takes:
  $ sgen run errors/macro_arity.sg
  error: macro 'two' has no pattern taking 1 argument
    --> errors/macro_arity.sg:3:1
  
      3 | (two a)
        | ^
    hint: 'two' is defined for 2 arguments.
  
  [1]

Test that the arity error is found inside a term and lists every arity:
  $ sgen run errors/macro_arity_nested.sg
  error: macro 'pair' has no pattern taking 3 arguments
    --> errors/macro_arity_nested.sg:4:18
  
      4 | (show (exec [(+f (pair a b c))]))
        |                  ^
    hint: 'pair' is defined for 1 or 2 arguments.
  
  [1]

Test macro that expands to a call of itself:
  $ sgen run errors/macro_loop.sg
  error: macro expansion is nested more than 200 levels deep (at 'loop')
    --> errors/macro_loop.sg:2:17
  
      2 | (macro (loop X) (loop X))
        |                 ^
    hint: A macro probably expands to a call of itself, directly or through another macro.
  
  [1]

Test macro parameter that is not a variable:
  $ sgen run errors/macro_param.sg
  error: invalid macro argument: macro argument 'x' must be a variable (start with uppercase)
    --> errors/macro_param.sg:2:13
  
      2 | (macro (bad x) (show x))
        |             ^
    hint: Macro arguments must be variables (start with uppercase).
  
  [1]

Test that sgen preprocess reports macro errors too:
  $ sgen preprocess errors/macro_arity.sg
  error: macro 'two' has no pattern taking 1 argument
    --> errors/macro_arity.sg:3:1
  
      3 | (two a)
        | ^
    hint: 'two' is defined for 2 arguments.
  
  [1]

Import Errors
-------------

Test import of a file that does not exist (the message is not shown here
because the path it prints is written differently on each platform):
  $ sgen run errors/import_missing.sg 2>&1 | grep -c "failed to load file"
  1

Step Limit
----------

Test that an execution with infinitely many diagrams stops with an error:
  $ sgen run --max-steps 50 errors/step_limit.sg
  error: execution did not finish within 50 steps
    --> errors/step_limit.sg:2:7
  
      2 | (show (exec [(+c 0) out] *[(-c X) (+c (s X))]))
        |       ^
    hint: The constellation may have infinitely many diagrams. If it only needs more time, raise the limit with --max-steps.
  
  [1]

Test that a check that does not terminate is a failed check, and that the
items after it are still checked:
  $ sgen check --max-steps 50 errors/step_limit_check.sg
  error: execution did not finish within 50 steps
    --> errors/step_limit_check.sg:5:6
  
      5 | §(== (exec #start #loop) ok)
        |      ^
    hint: The constellation may have infinitely many diagrams. If it only needs more time, raise the limit with --max-steps.
  
  error: assertion failed
    --> errors/step_limit_check.sg:6:2
  
      6 | §(== a b)
        |  ^
  
    Expected: b
         Got: a
  
  [1]

Test that a cyclic proof-structure is rejected by its MLL test:
  $ sgen check errors/mll_cycle.sg
  error: execution did not finish within 5000 steps
    --> errors/mll_cycle.sg:10:1
  
     10 | (:: cyclic (⊗ a b))
        | ^
    hint: The constellation may have infinitely many diagrams. If it only needs more time, raise the limit with --max-steps.
  
  [1]
