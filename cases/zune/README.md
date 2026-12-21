# Zune 30 freeze, 2008

On 31 December 2008, the last day of a leap year, every Zune 30 froze at boot. Microsoft blamed "a bug in
the internal clock driver related to the way the device handles a leap year", and the fix was to wait for
1 January.

## The original

Microsoft never published it. This is the date conversion from Freescale's real-time clock driver, as
reproduced by [Make](https://makezine.com/2008/12/31/cause-of-zune-leapyear-problem-free/) and by
[Scott Hanselman](https://www.hanselman.com/blog/back-to-basics-explore-the-edge-cases-or-date-math-will-get-you):

```c
year = ORIGINYEAR; /* = 1980 */
while (days > 365)
{
    if (IsLeapYear(year))
    {
        if (days > 366)
        {
            days -= 366;
            year += 1;
        }
    }
    else
    {
        days -= 365;
        year += 1;
    }
}
```

On day 366 of a leap year neither branch changes `days`, and the loop never ends.

## The port

[`buggy/rtc/src/main.rt`](buggy/rtc/src/main.rt), marked `#[total]`: the function must return. Like goto fail,
this is caught because of a contract, since Rattle lets a function without one loop forever.

## What Rattle said

With the loop's measure, `days`, the only goal left is that it gets smaller.

<!-- compiler-output -->
```text
error: `convert_days` has goals that its tactic doesn't prove
  --> rtc/src/main.rt:13:1
   |
13 | pub fn convert_days(total_days: u32) -> (u32, u32) {
   | ^
    given loop-days : convert_days-loop-days → Type κ
    given loop-days-measure : convert_days-loop-days-measure → ℕ
    goal loop-days-smaller, line 16 : (convert_days.loop-days-measure { args = { total_days = args.total_days; }; days = if-is_leap_year.days; year = if-is_leap_year.year; }) < (convert_days.loop-days-measure { args = { total_days = args.total_days; }; days = loop-days.days; year = loop-days.year; })
```
<!-- /compiler-output -->

## The fix

[`fixed/`](fixed/rtc/src/main.rt) stops at day 366, which is 31 December, and proves with the same invariant
and measure.

## What Rust would do

Compile it. Rust doesn't check that loops end.
