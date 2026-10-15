# HW3 - Sequential Median Finder

NYCU Digital Circuit Design - Homework #3

## Description

`find_median` module: a clocked FSM (`IDLE -> READ -> SORT -> CALC`) that
streams in up to 32 16-bit values via `seq`/`data_valid`, sorts them with a
multi-cycle insertion-sort sub-FSM (one compare/shift per clock edge), and
asserts `valid` for one cycle together with `median` — the average of the
two middle values for an even count, the middle value for an odd count.

## Files

| File | Description |
|------|-------------|
| `find_median.v` | FSM + insertion-sort median module — per [LINTING.md](../LINTING.md), the only file submitted to the grader |
| `hw3_tb.v` | provided single-sequence testbench (n=7) |
| `hw3_ext_tb.v` | extended self-checking testbench, 17 cases (n=1, n=2 edge values incl. 0xFFFF duplicates, n=32 max length, sorted/reverse order, back-to-back re-invocation) |
| `dcd26_Verilog_HW#3.pdf` | homework spec |

## Simulation

```bash
iverilog -o hw3 find_median.v hw3_ext_tb.v && vvp hw3
```

Both testbenches print PASS/FAIL per case plus a final pass/fail count to
stdout. Lint check: `.\lint.ps1 HW3\find_median.v -Top find_median` — this is
the check that previously caught a WIDTHEXPAND grading failure (see
[LINTING.md](../LINTING.md)).
