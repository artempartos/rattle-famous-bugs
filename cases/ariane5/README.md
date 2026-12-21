# Ariane 5 Flight 501, 1996

37 seconds after ignition, both of Ariane 5's inertial reference units shut down on the same unhandled
exception, and the rocket broke up. The exception came from converting the horizontal bias BH from a 64-bit
float to a 16-bit signed integer. That conversion was left unprotected because BH was believed to be
physically limited, which held for Ariane 4's trajectory and not for Ariane 5's.

## The original

The flight code isn't public; the Ada snippets that circulate online are reconstructions. The
[Inquiry Board's report](https://esamultimedia.esa.int/docs/esa-x-1819eng.pdf) says:

> The internal SRI software exception was caused during execution of a data conversion from 64-bit floating
> point to 16-bit signed integer value. The floating point number which was converted had a value greater
> than what could be represented by a 16-bit signed integer.

and, on why it was unprotected:

> ...they were either physically limited or that there was a large margin of safety, a reasoning which in
> the case of the variable BH turned out to be faulty.

## The port

[`buggy/sri/src/main.rt`](buggy/sri/src/main.rt):

```rust
pub fn pack_horizontal_bias(bh: f64) -> i16 {
    bh as i16
}
```

## What Rattle said

In plain Rattle, `as` from a float has to be exact: the value must be whole and must fit. Even `1.5 as i16`
needs a proof. The belief that BH was physically limited would have had to be written down and proved.

<!-- compiler-output -->
```text
error: `pack_horizontal_bias` has goals that its tactic doesn't prove
 --> sri/src/main.rt:6:1
  |
6 | pub fn pack_horizontal_bias(bh: f64) -> i16 {
  | ^
    goal cast-result, line 7 : (converted exactly (floats (plain_float binary64)) (int_sort i16) args.bh).Defined
```
<!-- /compiler-output -->

## The fix

The Board's recommendation R3: "Do not allow any sensor ... to stop sending best effort data."
[`fixed/`](fixed/sri/src/main.rt) asks for clamping by name, `FloatCast::<i16>::cast(bh)`, so the choice is
in the code for a reviewer to see. The other way out is a `requires` on BH's range, which every caller would
then have to prove from the trajectory: the data the report says was left out of the SRI's specification.

## What Rust would do

Compile it, and saturate silently to 32767. In this flight that would have avoided the crash by luck,
since BH served no purpose after lift-off; the same cast elsewhere would feed a wrong value to guidance.
Before Rust 1.45 the out-of-range cast was undefined behaviour.

## Sources

- [ARIANE 5 Flight 501 Failure, Report by the Inquiry Board](https://esamultimedia.esa.int/docs/esa-x-1819eng.pdf), 19 July 1996
