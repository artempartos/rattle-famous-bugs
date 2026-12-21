# Famous bugs Rattle refuses to compile

Eleven famous bugs, ported to [Rattle](https://github.com/anthropics/rattle), Anthropic's new Rust-like
language in which every `+`, every `a[i]` and every `as` is something the compiler has to prove. Each port
is refused at the line that caused the bug, and its fix proves.

Heartbleed, the copy that leaked servers' memory:

```text
error: `process_heartbeat` has goals that its tactic doesn't prove
    goal index-requires, line 23 : ⟦fits self slice⟧ where self = { start = 3; end = 3 + payload.result; }, slice = args.record
```

Therac-25, the one-byte flag that skipped a safety check on every 256th pass:

```text
error: `set_up_test_pass` has goals that its tactic doesn't prove
    goal overflow_add-result, line 10 : (args.class3 + 1) < (2 ^ 8)
      -- The hypotheses hold, and the goal fails, [...] at `known.args.class3` = `255`
```

Apple's goto fail, where the prover found the forged signature by itself:

```text
error: `ssl_verify_signed_server_key_exchange` has goals that its tactic doesn't prove
    goal returns, line 40 : ⟦result ≡ pos 0 → signature ≡ specs.sign key (specs.sha1 client_random server_random signed_params)⟧
      -- [...] `known.args.signature` = `1`, `known.args.key` = `0`, [...] `known.fail.err` = `RattleIntegers.Integer.pos 0`
```

## The eleven

| Bug | Year | What the compiler couldn't prove | Safe Rust |
|---|---|---|---|
| [Heartbleed](cases/heartbleed) | 2014 | `&record[3..3 + payload]` lies inside the record | compiles; panics at run time |
| [CrowdStrike Channel File 291](cases/crowdstrike) | 2024 | `inputs[field]`: the field is one of the 20 | compiles; panics, which in a kernel driver is still a blue screen |
| [Ariane 5 Flight 501](cases/ariane5) | 1996 | `bh as i16`: the value is whole and fits | compiles; saturates silently |
| [Apple goto fail](cases/gotofail) | 2014 | its contract: 0 only for a valid signature | compiles, with a warning |
| [Bloch's binary search](cases/binsearch) | 2006 | `low + high` fits in an `i32`, and, after the fix, `low + 1` | compiles; panics in debug, wraps in release |
| [Therac-25](cases/therac25) | 1987 | `class3 + 1` fits in a byte: fails at 255 | compiles; wraps to 0 in release |
| [Cloudbleed](cases/cloudbleed) | 2017 | `buf[p]`: `p` is inside the buffer | compiles; panics |
| [Zune 30](cases/zune) | 2008 | the loop gets closer to its end | compiles; hangs |
| [Boeing 787 GCU](cases/boeing787) | 2015 | `uptime_cs + 1` fits in an `i32` | compiles; wraps in release |
| [Bitcoin value overflow](cases/bitcoin) | 2010 | the sum of the outputs fits in an `i64` | compiles; wraps in release |
| [sudo Baron Samedit](cases/sudo) | 2021 | the read index stays inside the argument | compiles; panics |

Each case has the story, the original code with a link to it, the port, the compiler's output, and the fix.

The binary search has a bonus. Bloch's fix proves, and then the compiler refuses the line he didn't change:
`-(low + 1)` overflows for an array of 2^31 - 1 elements and a key above them all. In Java it overflows twice
and lands on the right answer, which may be why nobody noticed.

## How it works

Rattle turns each operation that could go wrong into a goal: an index must be in bounds, a sum must fit,
a cast must be exact. A build checks every goal with AnTT, the proof assistant that ships with Rattle, and
fails if one doesn't hold. Functions can also state what they are for, in `requires` and `ensures`
contracts, and those are goals too.

Each case has two variants, `buggy/` and `fixed/`. They share their contracts, specs and proof files: the
same loop invariants and the same default tactic. Only the code differs, as it did in the real fix. The one
exception is Bitcoin, whose fix introduced the `MAX_MONEY` bound that its loop invariant states.

Nine of the eleven are caught by goals that every Rattle program has. Two need a contract that says what
the function is for: goto fail (`ensures` the signature was checked) and Zune (`#[total]`: the function
returns). Without those, Rattle compiles them too.

## What Rattle would not have caught

- **The Patriot missile at Dhahran, 1991.** Rounding error that built up over 100 hours, in a clock kept in
  tenths of a second. Nothing overflowed. Rattle can prove bounds on rounding error, but only if someone writes
  them down. ([GAO/IMTEC-92-26](https://www.gao.gov/products/imtec-92-26))
- **Log4Shell, 2021.** The code did what it was built to do: look up JNDI names in log messages. A dangerous
  feature in memory-safe code fails no goal. ([CVE-2021-44228](https://nvd.nist.gov/vuln/detail/CVE-2021-44228))
- **The xz backdoor, 2024.** It came in through the build, from a disguised test file. Rattle's README says
  so plainly: "A check does not defend against hostile build files or forged caches."
  ([CVE-2024-3094](https://nvd.nist.gov/vuln/detail/CVE-2024-3094))
- **Spectre and other timing side channels.** Rattle "can't show liveness or security properties around
  timing or side channels", and its x86 model assumes the processor has no bugs.

## The fine print

- **These are ports.** The C, C++, Java and assembly originals are translated into small Rattle functions
  that keep the faulty logic. Where the original code isn't public (CrowdStrike, Ariane 5, Therac-25, the
  787), the port is a model built from the official report, and its README quotes the report.
- **Rattle is a research preview.** Anthropic says it has known holes, isn't maintained and shouldn't be
  used in production.
- **The toolchain.** The outputs here come from [punnerud/rattle](https://github.com/punnerud/rattle), a
  community port of Rattle to Apple silicon, at commit `07a12b43` with its release
  `rattle-native-aarch64-macos-2026-12-20` (`rattle` sha256 `5b3a72f7...`). Its prover is Rattle's: the
  verdicts cover each program's MIR. Rechecking them with Anthropic's own toolchain on x86-64 Linux is still
  to do.
- **"Safe Rust"** means what a default build of the same port in safe Rust would do: indexing panics,
  integer overflow panics in debug builds and wraps in release builds, and `as` from a float saturates.

## Run it

You need an Apple silicon Mac with Xcode's command line tools, and
[punnerud/rattle](https://github.com/punnerud/rattle) checked out at `07a12b43`, with its release installed
(see its `rattle/tools/release/GETTING-STARTED.md`). Then:

```sh
export RATTLE_SRC=/path/to/punnerud-rattle/rattle    # the checkout's rattle/ folder
export PATH=/path/to/prefix/bin:$PATH                  # where install.sh put `rattle`
scripts/check.sh                                      # every case: buggy refused, fixed proved
scripts/check.sh heartbleed                           # one case
```

The first run proves the standard library once, which took 10 minutes on an M4 Pro. After that, a case
takes about 15 seconds.

## License

Apache License 2.0, like Rattle. The quoted code belongs to its authors, under their licenses.
