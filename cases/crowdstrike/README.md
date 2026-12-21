# CrowdStrike Falcon, Channel File 291, 2024

On 19 July 2024 a content update for CrowdStrike's Falcon sensor crashed about 8.5 million Windows machines.
The new template type defined 21 input fields, but the sensor passed the Content Interpreter only 20 values.
A new template instance compared against the 21st, and the read went past the end of the array.

## The original

The code isn't public. CrowdStrike's
[root cause analysis](https://www.crowdstrike.com/wp-content/uploads/2024/08/Channel-File-291-Incident-Root-Cause-Analysis-08.06.2024.pdf)
says:

> The Content Interpreter expected only 20 values. Therefore, the attempt to access the 21st value produced an
> out-of-bounds memory read beyond the end of the input data array and resulted in a system crash.

Its appendix shows the faulting load in `TemplateGetString`, `mov r8,qword ptr [rax+r11*8]`, with `r11 = 0x14`:
index 20 into an array of 20 pointers. Testing missed it because every tested instance had a wildcard in
the 21st field, and a wildcard never reads the input.

## The port

A model built from that report, not CrowdStrike's code: [`buggy/falcon/src/main.rt`](buggy/falcon/src/main.rt).

```rust
pub fn criterion_input(inputs: &[u64; INPUTS], field: usize) -> u64 {
    inputs[field]
}
```

## What Rattle said

A proof covers every path, so the wildcard can't hide this one.

<!-- compiler-output -->
```text
error: `criterion_input` has goals that its tactic doesn't prove
 --> falcon/src/main.rt:9:1
  |
9 | pub fn criterion_input(inputs: &[u64; INPUTS], field: usize) -> u64 {
  | ^
    goal in_bounds-inputs, line 10 : args.field < 20
```
<!-- /compiler-output -->

## The fix

CrowdStrike added a bounds check to the interpreter on 25 July, and a check of the number of inputs to the
Content Validator. [`fixed/`](fixed/falcon/src/main.rt) writes the interpreter's assumption as a contract,
`requires { field < types.INPUTS }`, so the code that loads a channel file can't call it without checking.

## What Rust would do

Compile it. `inputs[20]` panics, and a panic in a kernel driver is still a blue screen.

## Sources

- CrowdStrike, [Technical Details: Falcon Content Update for Windows Hosts](https://www.crowdstrike.com/en-us/blog/falcon-update-for-windows-hosts-technical-details/)
- Microsoft, [Helping our customers through the CrowdStrike outage](https://blogs.microsoft.com/blog/2024/07/20/helping-our-customers-through-the-crowdstrike-outage/)
