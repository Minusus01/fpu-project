`include "fpu_testbench.v"
module tb_B;
    fpu_testbench #(.CHECK(0)) bench();
endmodule
// compile: iverilog -grelative-include -o ./build/fpu_b.vvp ./rtl/fpu_top.v ./tb/tb_B.v