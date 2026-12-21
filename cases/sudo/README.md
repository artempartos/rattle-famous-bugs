# sudo "Baron Samedit" (CVE-2021-3156), 2021

sudo's sudoers plugin unescaped backslashes while copying the command's arguments into a heap buffer. An
argument that ended in a single backslash made the copy skip onto the string's NUL, copy it, and keep going
past the end. Any local user could reach it without a password through `sudoedit -s`, and Qualys got root
on Ubuntu, Debian and Fedora. The bug was there from July 2011 until sudo 1.9.5p2.

## The original

`plugins/sudoers/sudoers.c` at [`SUDO_1_9_5p1`](https://github.com/sudo-project/sudo/blob/SUDO_1_9_5p1/plugins/sudoers/sudoers.c#L957-L978):

```c
for (to = user_args, av = NewArgv + 1; (from = *av); av++) {
    while (*from) {
        if (from[0] == '\\' && !isspace((unsigned char)from[1]))
            from++;
        *to++ = *from++;
    }
    *to++ = ' ';
}
```

## The port

[`buggy/sudoers/src/main.rt`](buggy/sudoers/src/main.rt) copies one argument. A C string is a slice that
ends in its NUL, and that is all the `requires` says about it. The loop invariant says the read index stays
inside the argument and the write index keeps pace; both variants share it.

## What Rattle said

The invariant breaks: after a trailing backslash, the read index steps past the NUL.

<!-- compiler-output -->
```text
error: `unescape_arg` has goals that its tactic doesn't prove
  --> sudoers/src/main.rt:15:1
   |
15 | pub fn unescape_arg(arg: &[u8], user_args: &mut [u8], start: usize) -> usize
   | ^
    given copy : unescape_arg-copy → Type κ
    goal copy-preserved, line 22 : unescape_arg.copy { this-call = this-call; args = args; arg = args.arg; user_args = { old = set copy.user_args copy.to element-arg-2.value; new = args.user_args.new; }; start = args.start; from = from.result; to = to.result; user_args-initial = args.user_args; from-initial = 0; to-initial = args.start; target = target; }
```
<!-- /compiler-output -->

## The fix

[Commit 1f86385](https://github.com/sudo-project/sudo/commit/1f8638577d0c80a4ff864a2aad80a0d95488e9a8)
skips a backslash only when the next byte isn't the NUL:

```diff
-                       if (from[0] == '\\' && !isspace((unsigned char)from[1]))
+                       if (from[0] == '\\' && from[1] != '\0' &&
+                               !isspace((unsigned char)from[1])) {
```

[`fixed/`](fixed/sudoers/src/main.rt) adds the same `arg[from + 1] != 0`, and proves.

## What Rust would do

Compile it. The slice port panics at `arg[len]`, so sudo aborts instead of overflowing the heap.

## Sources

- Qualys, [Baron Samedit advisory](https://www.qualys.com/2021/01/26/cve-2021-3156/baron-samedit-heap-based-overflow-sudo.txt)
- sudo, [Buffer overflow in command line unescaping](https://www.sudo.ws/security/advisories/unescape_overflow/)
