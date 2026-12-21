# Heartbleed (CVE-2014-0160), 2014

OpenSSL's heartbeat handler trusted the payload length that the peer sent, and echoed that many bytes back
without checking that the record held them. Each request could return up to 64 KB of the server's memory,
private keys included. OpenSSL 1.0.1 to 1.0.1f were vulnerable; 1.0.1g fixed it.

## The original

`ssl/t1_lib.c` at [`OpenSSL_1_0_1f`](https://github.com/openssl/openssl/blob/OpenSSL_1_0_1f/ssl/t1_lib.c#L2553-L2620):

```c
hbtype = *p++;
n2s(p, payload);
pl = p;
...
*bp++ = TLS1_HB_RESPONSE;
s2n(payload, bp);
memcpy(bp, pl, payload);
```

## The port

[`buggy/heartbeat/src/main.rt`](buggy/heartbeat/src/main.rt) keeps the reads and the copy; the random padding is left out.

```rust
let hbtype = record[0];
let payload = record[1] as usize * 256 + record[2] as usize;
...
response.extend_from_slice(&record[3..3 + payload]);
```

## What Rattle said

The last goal is Heartbleed: nothing shows that the record holds `payload` bytes after its header. The first
three are its smaller sibling, which OpenSSL fixed in the same commit: nothing shows that the record has a
header at all.

<!-- compiler-output -->
```text
error: `process_heartbeat` has goals that its tactic doesn't prove
  --> heartbeat/src/main.rt:11:1
   |
11 | pub fn process_heartbeat(record: &[u8]) -> Option<Vec<u8>> {
   | ^
    goal in_bounds-record, line 13 : 0 < (length args.record.now)
    goal in_bounds-record-2, line 14 : 1 < (length args.record.now)
    goal in_bounds-record-3, line 14 : 2 < (length args.record.now)
    goal index-requires, line 23 : ⟦fits self slice⟧ where self = { start = 3; end = 3 + payload.result; }, slice = args.record
```
<!-- /compiler-output -->

## The fix

[Commit 96db902](https://github.com/openssl/openssl/commit/96db9023b881d7cd9f379b0c154650d6c108e9a3), in
1.0.1g, adds two checks. Each one discharges one kind of goal above, and
[`fixed/`](fixed/heartbeat/src/main.rt) proves with them and nothing else.

```diff
+       if (1 + 2 + 16 > s->s3->rrec.length)
+               return 0; /* silently discard */
        hbtype = *p++;
        n2s(p, payload);
+       if (1 + 2 + payload + 16 > s->s3->rrec.length)
+               return 0; /* silently discard per RFC 6520 sec. 4 */
```

## What Rust would do

Compile it. `&record[3..3 + payload]` panics at run time, so the leak becomes a crash.

## Sources

- NVD, [CVE-2014-0160](https://nvd.nist.gov/vuln/detail/CVE-2014-0160); [heartbleed.com](https://heartbleed.com/)
