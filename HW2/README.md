# HW2 - 1-D Convolution

NYCU Digital Circuit Design - Homework #2

## Description

`conv` module: parameterized combinational 1-D convolution of a packed
signed input vector `X` (`NUM_VALS` x `WIDTH` bits) against a fixed 5-tap
signed kernel `K`, producing `NUM_VALS-4` outputs (`Y`, each `2*WIDTH` bits
wide): `Y[i] = sum_{j=0..4} X[i+j] * K[4-j]`, saturated to the signed
`2*WIDTH` range. Products are accumulated in a wider signed intermediate to
avoid overflow before saturation.

## Files

| File | Description |
|------|-------------|
| `conv.v` | convolution module |
| `conv_tb.v` | self-checking testbench, 8 cases incl. positive/negative saturation |
| `dcd26_Verilog_HW#2.pdf` | homework spec |

## Simulation

```bash
iverilog -o hw2 conv.v conv_tb.v && vvp hw2
```

Prints PASS/FAIL per case and a final pass/fail count to stdout (no
waveform dump). Lint check against the TA's grading tool, per
[LINTING.md](../LINTING.md): `.\lint.ps1 HW2\conv.v -Top conv`.
