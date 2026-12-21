# Apple "goto fail" (CVE-2014-1266), 2014

A duplicated `goto fail;` in Secure Transport jumped to the cleanup with `err == 0`. The function reported
success without ever calling `sslRawVerify`, so the server's signature over the key exchange was never
checked, and anyone on the network path could impersonate a TLS server to iOS and OS X.

## The original

`libsecurity_ssl/lib/sslKeyExchange.c` at
[`Security-55471`](https://github.com/apple-oss-distributions/Security/blob/Security-55471/libsecurity_ssl/lib/sslKeyExchange.c#L574-L652):

```c
    if ((err = SSLHashSHA1.update(&hashCtx, &serverRandom)) != 0)
        goto fail;
    if ((err = SSLHashSHA1.update(&hashCtx, &signedParams)) != 0)
        goto fail;
        goto fail;
    if ((err = SSLHashSHA1.final(&hashCtx, &hashOut)) != 0)
        goto fail;

    err = sslRawVerify(ctx, ...);
```

## The port

[`buggy/secure/src/main.rt`](buggy/secure/src/main.rt) keeps Apple's control flow, with `'fail: { ... }` and
`break 'fail;` for the label and the jumps. SHA-1 and RSA are toy stand-ins; the bug isn't in them.

This one is not caught by default. No index or arithmetic is wrong here. It is caught because the function
states what it is for:

```rust
pub fn ssl_verify_signed_server_key_exchange(...) -> i32
    ensures { result ≡ pos 0 → signature ≡ specs.sign key (specs.sha1 client_random server_random signed_params) }
```

## What Rattle said

The prover found the attack by itself: every input 0 and a signature of 1, which no key made, and the
function returns 0.

<!-- compiler-output -->
```text
error: `ssl_verify_signed_server_key_exchange` has goals that its tactic doesn't prove
  --> secure/src/main.rt:23:1
   |
23 | pub fn ssl_verify_signed_server_key_exchange(
   | ^
    goal returns, line 40 : ⟦result ≡ pos 0 → signature ≡ specs.sign key (specs.sha1 client_random server_random signed_params)⟧ where key = args.key, client_random = args.client_random, server_random = args.server_random, signed_params = args.signed_params, signature = args.signature, result = fail.err
      -- change the statement, or bring in a hypothesis that rules out the values shown — `grind_qf`: the goal does not follow.
      -- The hypotheses hold, and the goal fails, where it asks for `std.Path.◌≡◌ known.args.signature (Rattle.secure.specs.sign known.args.key (Rattle.secure.specs.sha1 known.args.client_random known.args.server_random known.args.signed_params))`
      -- at `Prim.Native.Nat.bit_xor known.args.key (Prim.Native.Nat.bit_xor (Prim.Native.Nat.bit_xor (Prim.Native.Nat.bit_xor 0 known.args.client_random) known.args.server_random) known.args.signed_params)`
```
<!-- /compiler-output -->

## The fix

`Security-55471.14` deleted the second `goto fail;`. [`fixed/`](fixed/secure/src/main.rt) deletes the stray
`break 'fail;` and proves the same contract.

## What Rust would do

Compile it, with an `unreachable_code` warning.

## Sources

- Adam Langley, [Apple's SSL/TLS bug](https://www.imperialviolet.org/2014/02/22/applebug.html)
- Apple, [About the security content of iOS 7.0.6](https://support.apple.com/en-us/HT202934)
