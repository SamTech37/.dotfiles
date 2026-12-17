# RTK - Rust Token Killer

**Usage**: Token-optimized CLI proxy (60-90% savings on dev operations)

## Meta Commands (always use rtk directly)

```bash
rtk gain              # Show token savings analytics
rtk gain --history    # Show command usage history with savings
rtk discover          # Analyze Claude Code history for missed opportunities
rtk proxy <cmd>       # Execute raw command without filtering (for debugging)
```

## Installation Verification

```bash
rtk --version         # Should show: rtk X.Y.Z
rtk gain              # Should work (not "command not found")
which rtk             # Verify correct binary
```

⚠️ **Name collision**: If `rtk gain` fails, you may have reachingforthejack/rtk (Rust Type Kit) installed instead.

## Prefix Every Command

Prefix every shell command with `rtk`, including each command in a `&&` or `;` chain (`rtk git add . && rtk git commit -m "msg"`). RTK filters the output of commands it knows and passes the rest through unchanged, so the prefix is always safe. Type it yourself instead of leaving it to the rewrite hook: in auto mode a command the hook changes after review can be refused.
