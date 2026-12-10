`include "unpacker.v" // include submodules for compiling
`include "post_processor.v"
`include "fpu_add_sub.v"
`include "fpu_mul.v"
`include "fpu_div.v"

module fpu_top( // the top wrapper
    // input control
    input clk, // clock
    input rst, // reset signal that set the values inside always blocks back to the default 

    input wire [31:0] op_a,
    input wire [31:0] op_b,
    input wire [1:0] opcode,

    output wire [31:0] result, // 32 bit result

    // output flags
    output wire f_nan,
    output wire f_inf,
    output wire f_zero,
    output wire f_underflow,
    output wire f_overflow,
    output wire f_inexact
);
    // unpacker
    wire                sign_a, sign_b;
    wire signed [9:0]   exp_a, exp_b;
    wire [23:0]         man_a, man_b;
    wire                a_nan, a_inf, a_zero, a_norm, a_sub;
    wire                b_nan, b_inf, b_zero, b_norm, b_sub;

    // mul output
    wire                sign_mul;
    wire signed [9:0]   exp_mul;
    wire [47:0]         man_mul;
    wire                sticky_mul; // sticky bit for rounding
    wire                mul_nan, mul_inf, mul_zero;

    // div output
    wire                sign_div;
    wire signed [9:0]   exp_div;
    wire [47:0]         man_div;
    wire                sticky_div; // sticky bit for rounding
    wire                div_nan, div_inf, div_zero;

    // add/sub output
    wire                sign_as;
    wire signed [9:0]   exp_as;
    wire [47:0]         man_as;
    wire                sticky_as; // sticky bit for rounding
    wire                as_nan, as_inf, as_zero;

    // selected unnormalized result
    // opcode 00 = add
    // 01 = sub
    // 10 = mul
    // 11 = div

    wire sign_sel = opcode[1] ? opcode[0] ? sign_div : sign_mul : sign_as;
    wire signed [9:0] exp_sel = opcode[1] ? opcode[0] ? exp_div : exp_mul : exp_as;
    wire [47:0] man_sel = opcode[1] ? opcode[0] ? man_div : man_mul : man_as;
    wire sticky_sel = opcode[1] ? opcode[0] ? sticky_div : sticky_mul : sticky_as;
    wire sel_nan = opcode[1] ? opcode[0] ? div_nan : mul_nan : as_nan;
    wire sel_inf = opcode[1] ? opcode[0] ? div_inf : mul_inf : as_inf;
    wire sel_zero = opcode[1] ? opcode[0] ? div_zero : mul_zero : as_zero;


    // wire to submodules
    unpacker u_unp (
        .op_a(op_a), .op_b(op_b), // input
        .sign_a(sign_a), .sign_b(sign_b),
        .exp_a(exp_a), .exp_b(exp_b),
        .man_a(man_a), .man_b(man_b),
        .a_nan(a_nan), .a_inf(a_inf), .a_zero(a_zero), .a_norm(a_norm), .a_sub(a_sub),
        .b_nan(b_nan), .b_inf(b_inf), .b_zero(b_zero), .b_norm(b_norm), .b_sub(b_sub)
    );

    fpu_mul u_mul (
        // input
        .clk(clk), .rst(rst), .opcode(opcode),
        .sign_a(sign_a), .exp_a(exp_a), .man_a(man_a),
        .a_nan(a_nan), .a_inf(a_inf), .a_zero(a_zero), .a_norm(a_norm), .a_sub(a_sub),
        .sign_b(sign_b), .exp_b(exp_b), .man_b(man_b),
        .b_nan(b_nan), .b_inf(b_inf), .b_zero(b_zero), .b_norm(b_norm), .b_sub(b_sub),

        // output
        .sticky_out(sticky_mul),
        .sign_out(sign_mul), .exp_out(exp_mul), .man_out(man_mul),
        .out_nan(mul_nan), .out_inf(mul_inf), .out_zero(mul_zero)
    );

    fpu_div u_div (
        // input
        .clk(clk), .rst(rst), .opcode(opcode),
        .sign_a(sign_a), .exp_a(exp_a), .man_a(man_a),
        .a_nan(a_nan), .a_inf(a_inf), .a_zero(a_zero), .a_norm(a_norm), .a_sub(a_sub),
        .sign_b(sign_b), .exp_b(exp_b), .man_b(man_b),
        .b_nan(b_nan), .b_inf(b_inf), .b_zero(b_zero), .b_norm(b_norm), .b_sub(b_sub),

        // output
        .sticky_out(sticky_div),
        .sign_out(sign_div), .exp_out(exp_div), .man_out(man_div),
        .out_nan(div_nan), .out_inf(div_inf), .out_zero(div_zero)
    );

    fpu_add_sub u_as (
        // input
        .clk(clk), .rst(rst), .opcode(opcode),
        .sign_a(sign_a), .exp_a(exp_a), .man_a(man_a),
        .a_nan(a_nan), .a_inf(a_inf), .a_zero(a_zero), .a_norm(a_norm), .a_sub(a_sub),
        .sign_b(sign_b), .exp_b(exp_b), .man_b(man_b),
        .b_nan(b_nan), .b_inf(b_inf), .b_zero(b_zero), .b_norm(b_norm), .b_sub(b_sub),

        // output
        .sticky_out(sticky_as),
        .sign_out(sign_as), .exp_out(exp_as), .man_out(man_as),
        .out_nan(as_nan), .out_inf(as_inf), .out_zero(as_zero)
    );

    post_processor u_pp (
        // input (taken from the selected unnormalized values)
        .clk(clk), .rst(rst),
        .sign_in(sign_sel), .exp_in(exp_sel), .man_in(man_sel), .sticky_in(sticky_sel),
        .in_nan(sel_nan), .in_inf(sel_inf), .in_zero(sel_zero),

        // output
        .result(result),
        .out_nan(f_nan), .out_inf(f_inf), .out_zero(f_zero),
        .out_overflow(f_overflow), .out_underflow(f_underflow), .out_inexact(f_inexact)
    );
endmodule