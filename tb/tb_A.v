`include "fpu_testbench.v"
module tb_A;
    fpu_testbench #(.CHECK(1)) bench();
endmodule
// compile: iverilog -grelative-include -o ./build/fpu_a.vvp ./rtl/fpu_top.v ./tb/tb_A.v