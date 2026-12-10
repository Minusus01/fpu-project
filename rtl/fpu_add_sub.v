module fpu_add_sub (
    // Operation control: 0 = Add (A + B), 1 = Sub (A - B)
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
    output reg signed [9:0] exp_out,  // 10-bit signed (-512 to +511)
    output reg [47:0]       man_out,  // 48-bit unnormalized mantissa (binary point at bit 46 to match post_processor)
    output reg              sticky_out, // needed for rounding
    output reg              out_nan,
    output reg              out_inf,
    output reg              out_zero
);
    // 1. Flip sign of B if subtraction (A - B = A + (-B))
    wire eff_sign_b = opcode[0] ? ~sign_b : sign_b; // 0 = add, 1 = subtract

    // Internal variables for exponent alignment and mantissa add/sub
    reg signed [9:0] exp_diff;
    reg [47:0]       ext_man_a, ext_man_b;
    reg [47:0]       aligned_a, aligned_b;
    reg [48:0]       man_sum;   // 49-bit to capture carry-out on addition
    integer          shift_amt;

    always @(*) begin
        // Default values (prevents latches)
        sign_out  = 1'b0;
        exp_out   = 10'sd0;
        man_out   = 48'd0;
        out_nan   = 1'b0;
        out_inf   = 1'b0;
        out_zero  = 1'b0;

        exp_diff  = 10'sd0;
        ext_man_a = {1'b0, man_a, 23'd0};
        ext_man_b = {1'b0, man_b, 23'd0};
        aligned_a = 48'd0;
        aligned_b = 48'd0;
        man_sum   = 49'd0;
        sticky_out    = 1'b0;
        shift_amt = 0;

        // 3. Special cases (matching IEEE 754 Add/Sub table in project doc)
        if (opcode[1] || rst) begin // before checking special cases, check if the module should run (first bit of the opcode == 0 or reset signal -> skip)
            // execute no logic and skip the entire module
        end else if (a_nan || b_nan) begin
            out_nan = 1'b1;
        end else if (a_inf && b_inf) begin
            if (sign_a != eff_sign_b) begin
                // (+inf) + (-inf) or (-inf) + (+inf) = NaN
                out_nan = 1'b1;
            end else begin
                out_inf  = 1'b1;
                sign_out = sign_a;
            end
        end else if (a_inf) begin
            out_inf  = 1'b1;
            sign_out = sign_a;
        end else if (b_inf) begin
            out_inf  = 1'b1;
            sign_out = eff_sign_b;
        end else if (a_zero && b_zero) begin
            out_zero = 1'b1;
            // (-0) + (-0) = -0; all other combinations (+0+0, +0-0, -0+0) = +0
            sign_out = sign_a & eff_sign_b;
        end else if (a_zero) begin
            sign_out = eff_sign_b;
            exp_out  = exp_b;
            man_out  = ext_man_b;
        end else if (b_zero) begin
            sign_out = sign_a;
            exp_out  = exp_a;
            man_out  = ext_man_a;
        end else begin
            // 4. Normal & Subnormal Addition / Subtraction
            // Step A: Compare exponents and align smaller operand
            if (exp_a >= exp_b) begin
                exp_out   = exp_a;
                exp_diff  = exp_a - exp_b;
                aligned_a = ext_man_a;

                if (exp_diff >= 10'sd48) begin
                    sticky_out    = |ext_man_b;
                    aligned_b = {47'd0, sticky_out};
                end else begin
                    shift_amt = exp_diff;
                    sticky_out    = |(ext_man_b & ((48'd1 << shift_amt) - 48'd1));
                    aligned_b = (ext_man_b >> shift_amt) | {47'd0, sticky_out};
                end
            end else begin
                exp_out   = exp_b;
                exp_diff  = exp_b - exp_a;
                aligned_b = ext_man_b;

                if (exp_diff >= 10'sd48) begin
                    sticky_out    = |ext_man_a;
                    aligned_a = {47'd0, sticky_out};
                end else begin
                    shift_amt = exp_diff;
                    sticky_out    = |(ext_man_a & ((48'd1 << shift_amt) - 48'd1));
                    aligned_a = (ext_man_a >> shift_amt) | {47'd0, sticky_out};
                end
            end

            // Step B: Same sign -> Add mantissas; Opposite sign -> Subtract smaller from larger
            if (sign_a == eff_sign_b) begin
                sign_out = sign_a;
                man_sum  = {1'b0, aligned_a} + {1'b0, aligned_b};
                // With hidden bit at bit 46, sum cannot exceed bit 47; post_processor handles bit 47 carry via lz = 0.
                man_out  = man_sum[47:0];
            end else begin
                if (aligned_a == aligned_b) begin
                    // Exact cancellation (x - x = +0 in round-to-nearest-even)
                    sign_out = 1'b0;
                    exp_out  = 10'sd0;
                    man_out  = 48'd0;
                    out_zero = 1'b1;
                end else if (aligned_a > aligned_b) begin
                    sign_out = sign_a;
                    man_out  = aligned_a - aligned_b;
                end else begin
                    sign_out = eff_sign_b;
                    man_out  = aligned_b - aligned_a;
                end
            end
        end
    end
endmodule
