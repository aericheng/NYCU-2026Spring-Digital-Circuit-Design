# Digital Circuit Design — NYCU, Spring 2026

國立陽明交通大學「數位電路設計」課程作業集

## Course Info ｜ 課程資訊

- **Institution:** National Yang Ming Chiao Tung University (NYCU 國立陽明交通大學)
- **Semester:** Spring 2026（114學年度第2學期）
- **Course:** Digital Circuit Design 數位電路設計（undergraduate, 資訊共同）
- **Instructor:** 蔡淳仁 Chun-Jen Tsai
- **Field:** Digital Hardware Design / Verilog

## Overview

This repository collects four Verilog homework assignments from the NYCU
Digital Circuit Design course: a BCD (binary-coded decimal) calculator, a
combinational 1-D convolution module with saturating arithmetic, an FSM-driven
sequential median finder, and a memory-mapped convolution controller that
reads/writes an external SRAM. Each assignment is verified against both
Icarus Verilog (local simulation) and Verilator (`--lint-only -Wall`, the
TA's grading environment).
本作業集收錄四份 Verilog 課程作業：BCD 十進位計算機、飽和運算 1-D 卷積模組、
FSM 驅動的序列式中位數求解器，以及讀寫外部 SRAM 的記憶體卷積控制器，皆同時通過
Icarus Verilog 模擬與 Verilator lint 檢查。

## Contents ｜ 內容

| Folder | Topic | Summary |
|--------|-------|---------|
| [HW1](HW1/) | BCD Calculator（BCD 十進位計算機） | `bcd_calc` module: 4-digit BCD-encoded addition/subtraction on two 16-bit inputs, with an error flag for invalid (out-of-range) BCD digits. Includes its own README and basic and extended testbenches. |
| [HW2](HW2/) | 1-D Convolution（一維卷積） | `conv` module: parameterized combinational convolution of a packed signed input vector against a fixed 5-tap kernel, with explicit width extension and saturating output arithmetic (Verilator-clean, zero lint warnings). |
| [HW3](HW3/) | Sequential Median Finder（序列式中位數求解） | `find_median` module: a multi-state FSM (IDLE → READ → SORT → CALC) that streams in a sequence of values, sorts them via a multi-cycle insertion-sort sub-FSM, and outputs the median — refactored for Verilator strict-lint grading (fixed a prior `WIDTHEXPAND` grading failure). |
| [HW4](HW4/) | Memory Convolution Controller（記憶體卷積控制器） | `conv` module: a synchronous sequential circuit that reads 16 signed integers from an external synchronous SRAM, convolves them with a fixed 1×5 kernel (reusing the HW2 convolution definition), saturates the results, and writes them back to SRAM — includes an `sram.v` behavioral memory model and multiple SRAM testbench variants (`sim/`) for spec/strict/saturation-boundary checks. |

## Notes

This course repository did not previously have a top-level README; the topic
summaries above were derived directly from the Verilog source, its inline
comments, and HW1's own README. HW2, HW3, and HW4 now each have their own
README as well (module interface, file listing, how to simulate), added the
same way — from source and testbench content only. Do not upload testbench
files as homework submissions — only the module file(s) the spec asks for
(see `HW3/find_median.v` for the module the grader expects). Commit history
has been preserved from the original repository.

## 課程資料說明 / Course materials

老師／助教發的作業說明與講義屬授課教師的著作，已從本 repo 移除；需要題目請向該課程索取。課程提供、執行程式所需的檔案（程式框架、測試程式、輸入資料等）仍保留。
Instructor-provided assignment handouts and slides have been removed from this repository; please obtain them from the course. Course-provided files needed to run the code (starter code, test benches, input data) are kept.
