# Digital Circuit Design — homework repo

## Grading environment vs local environment

- **Local (Windows):** Icarus Verilog (`iverilog`). Does not check WIDTHEXPAND
  / WIDTHTRUNC / many other lint classes. A design that runs fine here can
  still fail the TA's grader.
- **TA (Linux):** Verilator, typically `verilator --lint-only -Wall` (or
  `-Wall -Werror` in a build). HW3 was previously graded 0 because of
  `WIDTHEXPAND` warnings that Icarus silently ignored. See git log for the
  fix pattern (commit on `find_median.v`).

## Required pre-submission check

Before declaring any Verilog homework "done" or recommending submission:

1. Run `.\lint.ps1 <path-to-.v>` from the repo root.
2. It must print `OK: ... clean under verilator --lint-only -Wall.`
3. If Verilator is not installed in WSL yet, install it once:
   ```
   wsl -d Ubuntu -- sudo apt update
   wsl -d Ubuntu -- sudo apt install -y verilator
   ```

If `lint.ps1` reports warnings, fix them at the source (match widths
explicitly, use sized literals like `6'd1`, avoid `integer` loop vars when
comparing against narrow `reg`s) rather than suppressing them.

## Width-warning fix conventions used in this repo

- Loop counters that get compared with a narrow register: declare the
  counter at that narrow width (e.g. `reg [5:0] ci` to match `reg [5:0] n`)
  and use sized literals everywhere (`6'd0`, `6'd1`, `6'd32`).
- Arithmetic that may expand width: extend operands explicitly with
  concatenation (`{1'b0, x}`) before the operator, rather than relying on
  implicit expansion. See `HW2/conv.v` for the sign-extension pattern.
- Submission: only upload the module file(s) the spec asks for (e.g.
  `find_median.v` for HW3). Do **not** upload testbenches.
