
# Single-precision FPU Simulation

## Objective

Using Verilog to design and simulate a simple Single-precision Floating-point Unit that performs 4 fundamental arithmetic operations: addition, subtraction, multiplication, and division.

## Compiling & Simulating an example
Compiling: simply run `iverilog -o ./build/fpu.vvp ./rtl/fpu_top.v ./tb/tb_fpu.v` in project root folder

Simulating: run `vvp ./build/fpu.vvp`

## Tools

- Verilog
- Icarus Verilog
- GTKWave
- Git

## Project structure

- rtl/: Hardware modules
- tb/: Testbenches
- tests/: Test vectors and expected results
- scripts/: Simulation scripts
- docs/: Specifications and diagrams
- build/: Generated files, excluded from Git

## Members

| Member   | Main responsibility              |
| -------- | -------------------------------- |
| Person 1 | Unpacker, wrapper, integration   |
| Person 2 | Multiplication and division      |
| Person 3 | Addition and subtraction         |
| Person 4 | Normalization, rounding, packing |
| Person 5 | Testbench and reference model    |
