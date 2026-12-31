# Command output

Command output here is condensed to save tokens, keeping every signal and
dropping costly noise. Treat it as the complete result: run commands
normally, and batch related commands into one call to avoid extra turns.
Truncated results state their recovery path in their own output. Re-run a
command as `rtk bypass <cmd>` only when its result is unusable: empty when
output was clearly expected, contradicting its exit code, or garbled.

Reading code never needs bypass: `sed -n 'A,Bp' file`, `cat` and `ssh` output
come through uncut. `grep` shortens long lines and lists 25 matches per file,
so use it to locate, then read just that range with `sed -n`.
