# Therac-25, 1987

The Therac-25 radiation therapy machine massively overdosed six people between 1985 and 1987. In the second
accident at Yakima, the cause was a one-byte flag that the Set-Up Test incremented on every pass instead of
setting it. On every 256th pass it wrapped to zero, and zero meant "don't check the upper collimator". The
beam came on at full power with nothing in its path.

## The original

The machine ran PDP-11 assembly, which isn't public. Nancy Leveson's investigation
([Safeware, Appendix A](http://sunnyday.mit.edu/papers/therac.pdf), pp. 35-38) describes it:

> In the code, the Class3 variable is incremented by one in each pass through Set Up Test. Since the Class3
> variable is one byte, it can only contain a maximum value of 255 decimal. Thus, on every 256th pass through
> the Set Up Test code, the variable will overflow and have a zero value.

## The port

A model built from that description: [`buggy/therac/src/main.rt`](buggy/therac/src/main.rt). Its contract
says what the flag is for: after a pass, the collimator check must run.

```rust
pub fn set_up_test_pass(class3: u8) -> u8
    ensures { result ≢ 0 }
{
    class3 + 1
}
```

## What Rattle said

The counterexample is the 256th pass.

<!-- compiler-output -->
```text
error: `set_up_test_pass` has goals that its tactic doesn't prove
 --> therac/src/main.rt:7:1
  |
7 | pub fn set_up_test_pass(class3: u8) -> u8
  | ^
    goal overflow_add-result, line 10 : (args.class3 + 1) < (2 ^ 8)
      -- change the statement, or bring in a hypothesis that rules out the values shown — `grind_qf`: the goal does not follow.
      -- The hypotheses hold, and the goal fails, where it asks for `Prim.Native.Nat.◌<◌ (Prim.Native.Nat.◌+◌ known.args.class3 1) (Prim.Native.Nat.◌^◌ 2 8)`, at `known.args.class3` = `255`
```
<!-- /compiler-output -->

## The fix

Leveson: "the program is changed so that the Class3 variable is set to some fixed nonzero value each time
through Set Up Test instead of being incremented." [`fixed/`](fixed/therac/src/main.rt) returns 1, and proves.

## What Rust would do

Compile it. A debug build panics on the 256th pass; a release build wraps to 0, which is the accident.

## Sources

- N. Leveson and C. Turner, "An Investigation of the Therac-25 Accidents", *IEEE Computer* 26(7), July 1993
