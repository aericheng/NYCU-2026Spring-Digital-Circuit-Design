# HW1 - BCD Calculator

NYCU Digital Circuit Design - Homework #1

## Description

A 4-digit BCD (Binary-Coded Decimal) calculator implemented in Verilog that supports addition and subtraction. The module takes two 16-bit BCD-encoded inputs (each representing a 4-digit decimal number) and produces a 16-bit result.

## Module Interface

```verilog
module bcd_calc(
    input        op,       // 0: addition, 1: subtraction
    input  [15:0] A,       // 4-digit BCD operand A
    input  [15:0] B,       // 4-digit BCD operand B
    output reg    err,     // error flag for invalid BCD input
    output reg [15:0] C    // result (A+B or A-B)
);
```

## Behavior

- **op = 0**: `C = A + B` (decimal addition)
- **op = 1**: `C = A - B` (decimal subtraction)
- **Invalid input**: If any BCD digit exceeds 9, `err` is set to 1 and `C` outputs `0xCCCC`.

## Files

| File | Description |
|------|-------------|
| `bcd_calc.v` | Main BCD calculator module |
| `hw1_tb.v` | Basic testbench (single test case) |
| `hw1_more_tb.v` | Extended testbench (multiple test cases) |
| `dcd25_Verilog_HW#1.pdf` | Homework specification |

## Simulation

Using Icarus Verilog:

```bash
iverilog -o hw1 bcd_calc.v hw1_tb.v
vvp hw1
```

Using Verilator:

```bash
verilator --binary --timing -j 0 -Wall hw1_tb.v bcd_calc.v
./obj_dir/Vhw1_tb
```

Waveform output is saved to `waveform.vcd` and can be viewed with GTKWave.
