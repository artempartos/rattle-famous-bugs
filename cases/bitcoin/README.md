# Bitcoin value overflow (CVE-2010-5139), 2010

Block 74638 held a transaction that created about 184 billion bitcoin. Each of its two outputs claimed
about 92.2 billion BTC. The node checked that each output was not negative, but not their sum: in `int64`
the two wrapped to -0.00997538 BTC, so the "inputs cover outputs" check passed. A fixed client shipped within
five hours, and the good chain overtook the bad one at block 74691.

## The original

`main.h` at [`4bd188c4`](https://github.com/bitcoin/bitcoin/blob/4bd188c4383d6e614e18f79dc337fbabe8464c82/main.h#L467-L528),
the parent of the fix:

```cpp
int64 GetValueOut() const
{
    int64 nValueOut = 0;
    foreach(const CTxOut& txout, vout)
    {
        if (txout.nValue < 0)
            throw runtime_error("CTransaction::GetValueOut() : negative value");
        nValueOut += txout.nValue;
    }
    return nValueOut;
}
```

## The port

[`buggy/ledger/src/main.rt`](buggy/ledger/src/main.rt).

## What Rattle said

<!-- compiler-output -->
```text
error: `get_value_out` has goals that its tactic doesn't prove
 --> ledger/src/main.rt:6:1
  |
6 | pub fn get_value_out(vout: &[i64]) -> Option<i64> {
  | ^
    given loop-n_value : get_value_out-loop-n_value → Type κ
    goal overflow_add-n_value_out, line 12 : InRange (int_sort i64) (loop-n_value.n_value_out +ℤ in-Some.field-0.now)
```
<!-- /compiler-output -->

## The fix

[Commit d4c6b90](https://github.com/bitcoin/bitcoin/commit/d4c6b90ca3f9b47adb1b2724a0c3514f80635c84),
"fix for block 74638 overflow output transaction", caps each output and the running total at
`MAX_MONEY`, 21 million BTC. [`fixed/`](fixed/ledger/src/main.rt) does the same and proves with one loop
invariant, `0 ≤ nValueOut ≤ MAX_MONEY`.

## What Rust would do

Compile it. A debug build panics; a release build wraps, which is the bug.

## Sources

- Bitcoin Wiki, [Value overflow incident](https://en.bitcoin.it/wiki/Value_overflow_incident)
- NVD, [CVE-2010-5139](https://nvd.nist.gov/vuln/detail/CVE-2010-5139)
