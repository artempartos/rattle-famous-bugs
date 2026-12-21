# Boeing 787 generator control units, 2015

Boeing found in the lab that a 787 left powered for 248 days could lose all AC electrical power, because
all four generator control units would go into failsafe mode at the same moment. The FAA ordered airlines
to power-cycle the aircraft at least every 120 days until new software shipped.

## The original

The code isn't public. [FAA AD 2015-09-07](https://www.federalregister.gov/documents/2015/05/01/2015-10066/airworthiness-directives-the-boeing-company-airplanes):

> This condition is caused by a software counter internal to the GCUs that will overflow after 248 days of
> continuous power.

The AD gives no width or rate. A signed 32-bit count of 10 ms ticks matches: 2^31 / 100 / 86,400 = 248.55 days.

## The port

[`buggy/gcu/src/main.rt`](buggy/gcu/src/main.rt), with that inferred counter.

## What Rattle said

<!-- compiler-output -->
```text
error: `tick` has goals that its tactic doesn't prove
 --> gcu/src/main.rt:7:1
  |
7 | pub fn tick(uptime_cs: i32) -> i32 {
  | ^
    goal overflow_add-result, line 8 : InRange (int_sort i32) (args.uptime_cs +ℤ (pos 1))
      -- change the statement, or bring in a hypothesis that rules out the values shown — `grind_qf`: the goal does not follow.
      -- The hypotheses hold, and the goal fails, where it asks for
      -- at `RattleIntegers.Integer.positive_part (RattleIntegers.Integer.◌+ℤ◌ known.args.uptime_cs (RattleIntegers.Integer.pos 1))` = `2147483648`
```
<!-- /compiler-output -->

## The fix

A wider counter is not enough by itself: Rattle still asks why it can't overflow.
[`fixed/`](fixed/gcu/src/main.rt) uses 64 bits and states how long the unit may stay powered,
`requires { uptime_cs <ℤ pos 4611686018427387904 }` (2^62 centiseconds, about 1.5 billion years), so the
power-cycle rule becomes a precondition that callers have to meet.

## What Rust would do

Compile it. A debug build panics; a release build, which is what firmware ships, wraps to a negative count.
