`timescale 1ns/1ps

module tb_demo;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 1;
    reg [31:0] op_a, op_b;
    reg [1:0] opcode = 0;
    integer op_number;
    wire [31:0] result;
    wire nan, inf, zero, overflow, underflow, inexact;

    fpu_top dut (
        .clk(clk), .rst(rst), .op_a(op_a), .op_b(op_b), .opcode(opcode),
        .result(result), .f_nan(nan), .f_inf(inf), .f_zero(zero),
        .f_overflow(overflow), .f_underflow(underflow), .f_inexact(inexact)
    );

    initial begin
        if (!$value$plusargs("A=%h", op_a) || !$value$plusargs("B=%h", op_b) ||
            !$value$plusargs("OP=%d", op_number) ||
            (^op_a === 1'bx) || (^op_b === 1'bx) ||
            (^op_number === 1'bx) || op_number < 0 || op_number > 3) begin
            $display("Usage: vvp tb_demo.vvp +A=<FP32 hex> +B=<FP32 hex> +OP=<0..3>");
            $finish_and_return(1);
        end

        @(negedge clk);
        opcode = op_number[1:0];
        rst = 0;
        @(posedge clk);
        #1;
        $display("A=%08h B=%08h OPCODE=%b", op_a, op_b, opcode);
        $display("RESULT=%08h FLAGS=%b", result, {nan, inf, zero, overflow, underflow, inexact});
        $finish;
    end
endmodule
