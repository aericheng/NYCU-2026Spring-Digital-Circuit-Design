# HW4 - Memory Convolution Controller

NYCU Digital Circuit Design - Homework #4

## Description

`conv` module: a synchronous FSM (`IDLE -> READ -> WRITE`) that reads
sixteen signed 16-bit values from `RAM[0..15]` of an external synchronous
SRAM, convolves them with the fixed kernel `{-12, 7, -3, 13, 4}` (HW2's
flipped-kernel definition), saturates each of the twelve results to the
signed 16-bit range, and writes them to `RAM[18..29]` (`RAM[16]`, `[17]`,
`[30]`, `[31]` are written as zero). `done` pulses for one cycle when the
write pass finishes.

## Files

| File | Description |
|------|-------------|
| `conv.v` | memory-convolution FSM — the only file uploaded to the grader (see inline comment in `sim/mem_conv_tb.v`) |
| `sram.v` | provided behavioral SRAM model (32 x 16-bit, sync read/write), preloaded with the spec's 16-value input sequence |
| `hw4_tb.v` | provided testbench exercising the raw `sram` module (read-then-write sweep) |
| `sim/mem_conv_tb.v` | local self-checking testbench wiring `conv` + `sram` per the spec block diagram, checked against a golden model computed in full 32-bit precision |
| `sim/sram_spec.v`, `sram_strict.v` | local SRAM variants: a clean deterministic copy of the provided model, and a read-enable-gated version used to confirm `conv.v` doesn't rely on the provided model's always-read behavior |
| `sim/sram_sat_hi.v`, `sram_sat_lo.v` | SRAM preloaded with all-`+32767` / all-`-32768` inputs, to drive the accumulator into positive/negative saturation |
| `dcd25_Verilog_HW#4.pdf` | homework spec |

## Simulation

```bash
iverilog -o hw4 conv.v sram.v sim/mem_conv_tb.v && vvp hw4
```

Prints an ok/FAIL line per RAM cell plus an ALL CHECKS PASSED / N CHECK(S)
FAILED summary to stdout. To run the read-gating or saturation scenarios,
swap `sram.v` for one of the `sim/sram_*.v` files (same module name, so
compile only one at a time). `hw4_tb.v` separately dumps a waveform to
`hw4_tb.vcd`; `sim/mem_conv_tb.v` does not dump a waveform. Lint check:
`.\lint.ps1 HW4\conv.v -Top conv`.
