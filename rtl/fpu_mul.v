module fpu_mul (
    input wire [1:0]  opcode, // changed is_sub into opcode, the second bit denotes subtraction mode
    input wire clk,
    input wire rst,

    // Inputs from Unpacker (operand A)
    input wire        sign_a,
    input wire signed [9:0]  exp_a,
    input wire [23:0] man_a,
    input wire        a_nan,
    input wire        a_inf,
    input wire        a_zero,
    input wire        a_norm,
    input wire        a_sub,

    // Inputs from Unpacker (operand B)
    input wire        sign_b,
    input wire signed [9:0]  exp_b,
    input wire [23:0] man_b,
    input wire        b_nan,
    input wire        b_inf,
    input wire        b_zero,
    input wire        b_norm,
    input wire        b_sub,

    // Unnormalized outputs to Post-processing
    output reg              sign_out,
    output reg signed [9:0] exp_out,    // 10-bit signed (-512 to +511)
    output reg [47:0]       man_out,    // 24-bit * 24-bit = 48-bit exact product
    output reg              sticky_out, // Always 0: all 48 product bits are passed to post-processing
    output reg              out_nan,
    output reg              out_inf,
    output reg              out_zero
);
    always @(*) begin
        // 1. Default values (prevents latches)
        sign_out   = sign_a ^ sign_b;
        exp_out    = 10'sd0;
        man_out    = 48'd0;
        sticky_out = 1'b0;
        out_nan    = 1'b0;
        out_inf    = 1'b0;
        out_zero   = 1'b0;

        // 2. Special cases (in strict priority order)
        if (!opcode[1] || opcode[0] || rst) begin // before checking special cases, check if the module should run (first bit of the opcode == 1 or reset signal -> skip)
            // execute no logic and skip the entire module
        end else if (a_nan || b_nan || (a_zero && b_inf) || (a_inf && b_zero)) begin
            out_nan = 1'b1;
        end else if (a_inf || b_inf) begin
            out_inf = 1'b1;
        end else if (a_zero || b_zero) begin
            out_zero = 1'b1;
        end else begin
            // 3. Normal & subnormal multiplication
            // 24-bit * 24-bit fits completely in 48 bits -> no bits lost -> sticky_out = 0
            exp_out    = exp_a + exp_b - 10'sd127;
            man_out    = man_a * man_b;
            sticky_out = 1'b0;
        end
    end
endmodule