
# Single-precision FPU Simulation

## Objective

Using Verilog to design and simulate a simple Single-precision Floating-point Unit that performs 4 fundamental arithmetic operations: addition, subtraction, multiplication, and division.

## Compiling
Testbench example: `iverilog -grelative-include -o ./build/fpu.vvp ./rtl/fpu_top.v ./tb/tb_fpu.v` in project root folder

Correctness test: `iverilog -grelative-include -o ./build/fpu_a.vvp ./rtl/fpu_top.v ./tb/tb_A.v`

## Simulating
Testbench example: `vvp ./build/fpu.vvp`

Correctness test: `vvp ./build/fpu_a.vvp`

Generated files are placed in `./build`

## Tools

- Verilog
- Icarus Verilog: Compiling and simulating verilog design
- GTKWave: Visualizing signals
- Berkeley SoftFloat (https://github.com/ucb-bar/berkeley-softfloat-3): Generating input vectors and expected outputs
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
