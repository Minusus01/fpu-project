module tb_fpu;
    // control
    reg clk;
    reg rst;

    // input
    reg [31:0] op_a;
    reg [31:0] op_b;
    reg [1:0]  opcode;

    // output
    wire [31:0] result;
    wire f_nan, f_inf, f_zero, f_underflow, f_overflow, f_inexact;

    /* opcodes
    00: add
    01: sub
    10: mul
    11: div
    */

    fpu_top u_fpu ( // wire to design
        .clk(clk), .rst(rst),
        .op_a(op_a), .op_b(op_b), .opcode(opcode),
        .result(result),
        .f_nan(f_nan), .f_inf(f_inf), .f_zero(f_zero), .f_underflow(f_underflow), .f_overflow(f_overflow), .f_inexact(f_inexact)
    );

    always #5 clk = ~clk; // flip clk every 5 ns (1 cycle = 10 ns)

    initial begin
        clk  = 1'b0;
        rst  = 1'b0; // rst = 1 will reset the entire fpu until it is 0

        // add
        op_a = 32'h40c00000; op_b = 32'h40400000; opcode = 2'b00; // 6.0 + 3.0 = 9.0
        #10; // give the fpu a full cycle to calculate
        $display("a=%h b=%h op=%b | result=%h | nan=%b inf=%b zero=%b overflow=%b underflow=%b inexact=%b",
                    op_a, op_b, opcode, result, f_nan, f_inf, f_zero, f_overflow, f_underflow, f_inexact);

        op_a = 32'hbfc00000; op_b = 32'h40100000; opcode = 2'b00; // -1.5 + 2.25 = 0.75
        #10;
        $display("a=%h b=%h op=%b | result=%h | nan=%b inf=%b zero=%b overflow=%b underflow=%b inexact=%b",
                    op_a, op_b, opcode, result, f_nan, f_inf, f_zero, f_overflow, f_underflow, f_inexact);

        // sub
        op_a = 32'h40000000; op_b = 32'h40400000; opcode = 2'b01; //  2.0 - 3.0 = -1.0
        #10;
        $display("a=%h b=%h op=%b | result=%h | nan=%b inf=%b zero=%b overflow=%b underflow=%b inexact=%b",
                    op_a, op_b, opcode, result, f_nan, f_inf, f_zero, f_overflow, f_underflow, f_inexact);

        op_a = 32'h40b00000; op_b = 32'h3fa00000; opcode = 2'b01; //  5.5 - 1.25 = 4.25
        #10;
        $display("a=%h b=%h op=%b | result=%h | nan=%b inf=%b zero=%b overflow=%b underflow=%b inexact=%b",
                    op_a, op_b, opcode, result, f_nan, f_inf, f_zero, f_overflow, f_underflow, f_inexact);

        // mul
        op_a = 32'h40200000; op_b = 32'hc0800000; opcode = 2'b10; //  2.5 * -4.0 = -10.0
        #10;
        $display("a=%h b=%h op=%b | result=%h | nan=%b inf=%b zero=%b overflow=%b underflow=%b inexact=%b",
                    op_a, op_b, opcode, result, f_nan, f_inf, f_zero, f_overflow, f_underflow, f_inexact);

        op_a = 32'h3fc00000; op_b = 32'h40500000; opcode = 2'b10; //  1.5 * 3.25 = 4.875
        #10;
        $display("a=%h b=%h op=%b | result=%h | nan=%b inf=%b zero=%b overflow=%b underflow=%b inexact=%b",
                    op_a, op_b, opcode, result, f_nan, f_inf, f_zero, f_overflow, f_underflow, f_inexact);

        // div
        op_a = 32'h41100000; op_b = 32'h40000000; opcode = 2'b11; //  9.0 / 2.0 = 4.5
        #10;
        $display("a=%h b=%h op=%b | result=%h | nan=%b inf=%b zero=%b overflow=%b underflow=%b inexact=%b",
                    op_a, op_b, opcode, result, f_nan, f_inf, f_zero, f_overflow, f_underflow, f_inexact);

        op_a = 32'h40000000; op_b = 32'h40400000; opcode = 2'b11; //  2.0 / 3.0 = 0.6666667 (inexact)
        #10;
        $display("a=%h b=%h op=%b | result=%h | nan=%b inf=%b zero=%b overflow=%b underflow=%b inexact=%b",
                    op_a, op_b, opcode, result, f_nan, f_inf, f_zero, f_overflow, f_underflow, f_inexact);

        $finish; // remember to end the simulation
    end
endmodule
