# Binary search midpoint overflow, 2006

In 2006 Joshua Bloch reported that the binary search in `java.util.Arrays`, which he had written from
*Programming Pearls*, computed `(low + high) / 2`. The sum overflows `int` once the array has about 2^30
elements. "It was reported to Sun recently when it broke someone's program, after lying in wait for nine
years or so."

## The original

As published in Bloch's post,
[Nearly All Binary Searches and Mergesorts are Broken](https://research.google/blog/extra-extra-read-all-about-it-nearly-all-binary-searches-and-mergesorts-are-broken/):

```java
while (low <= high) {
    int mid = (low + high) / 2;
    int midVal = a[mid];
    ...
}
return -(low + 1);  // key not found.
```

## The port

[`buggy/arrays/src/main.rt`](buggy/arrays/src/main.rt) keeps Java's 32-bit `int` indices, and its
`requires` says what a Java array allows: fewer than 2^31 elements. The loop invariant is the one a careful
reader would write, `0 ≤ low ≤ high + 1` and `high < a.length`, and both variants share it.

## What Rattle said

Two goals. The first is Bloch's bug. The second is in the line he didn't change.

<!-- compiler-output -->
```text
error: `binary_search` has goals that its tactic doesn't prove
 --> arrays/src/main.rt:5:1
  |
5 | pub fn binary_search(a: &[i32], key: i32) -> i32
  | ^
    given loop-low : binary_search-loop-low → Type κ
    goal overflow_add-mid, line 11 : InRange (int_sort i32) (loop-low.low +ℤ loop-low.high)
    goal overflow_add-result, line 21 : InRange (int_sort i32) (loop-low.low +ℤ (pos 1))
```
<!-- /compiler-output -->

## The fix, and the bug in the fix

Bloch's fix, `low + (high - low) / 2`, discharges the first goal. The second stays: with 2^31 - 1 elements
and a key above them all, the loop ends with `low = 2^31 - 1`, and `low + 1` overflows. In Java it overflows
twice and lands on the right answer, `Integer.MIN_VALUE`, which may be why nobody noticed.
[`fixed/`](fixed/arrays/src/main.rt) writes `-low - 1`, which never overflows, and proves.

## What Rust would do

Compile it. With `i32` indices a debug build panics on the add, and a release build wraps to a negative
`mid`. Idiomatic Rust uses `usize` indices, and a slice can't be long enough for `low + high` to overflow.
