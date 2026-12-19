
# Single-precision FPU Simulation

## Objective

Using Verilog to design and simulate a simple Single-precision Floating-point Unit that performs 4 fundamental arithmetic operations: addition, subtraction, multiplication, and division.

## Compiling
Testbench example: `iverilog -grelative-include -o ./build/fpu.vvp ./rtl/fpu_top.v ./tb/tb_fpu.v` in project root folder

Testbench A (correctness): `iverilog -grelative-include -o ./build/fpu_a.vvp ./rtl/fpu_top.v ./tb/tb_A.v`

Testbench B (performance & analysis): `iverilog -grelative-include -o ./build/fpu_b.vvp ./rtl/fpu_top.v ./tb/tb_B.v`

## Simulating
Testbench example: `vvp ./build/fpu.vvp`

Testbench A: `vvp ./build/fpu_a.vvp`

Testbench B: `vvp ./build/fpu_b.vvp`

Generated files are placed in `./build`

## Tools

- Verilog
- Icarus Verilog
- GTKWave: Visualizing signals
- Softfloat library: Generating input vectors and expected outputs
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
