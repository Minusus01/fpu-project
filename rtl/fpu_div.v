module fpu_div (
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
    output reg [47:0]       man_out,    // 48-bit quotient (binary point at bit 46 to match post_processor)
    output reg              sticky_out, // 1 if division has a non-zero remainder
    output reg              out_nan,
    output reg              out_inf,
    output reg              out_zero
);

    reg [4:0]        shift_a, shift_b;
    reg [23:0]       norm_man_a, norm_man_b;
    reg signed [9:0] norm_exp_a, norm_exp_b;
    reg [69:0]       dividend, quotient, rem;
    integer          k;

    always @(*) begin
        // 1. Default values (prevents latches)
        sign_out   = sign_a ^ sign_b;
        exp_out    = 10'sd0;
        man_out    = 48'd0;
        sticky_out = 1'b0;
        out_nan    = 1'b0;
        out_inf    = 1'b0;
        out_zero   = 1'b0;

        shift_a    = 5'd0;
        shift_b    = 5'd0;
        norm_man_a = 24'd0;
        norm_man_b = 24'd0;
        norm_exp_a = 10'sd0;
        norm_exp_b = 10'sd0;
        dividend   = 70'd0;
        quotient   = 70'd0;
        rem        = 70'd0;

        // 2. Special cases (in strict priority order)
        if (!opcode[1] || !opcode[0] || rst) begin // before checking special cases, check if the module should run (first bit of the opcode == 1 or reset signal -> skip)
            // execute no logic and skip the entire module
        end else if (a_nan || b_nan || (a_zero && b_zero) || (a_inf && b_inf)) begin
            out_nan = 1'b1;
        end else if (a_inf || b_zero) begin
            out_inf = 1'b1;
        end else if (a_zero || b_inf) begin
            out_zero = 1'b1;
        end else begin
            // 3. Pre-normalize mantissas (needed so subnormal inputs don't overflow/underflow the 48-bit window)
            for (k = 0; k < 24; k = k + 1) begin
                if (man_a[k]) shift_a = 23 - k;
                if (man_b[k]) shift_b = 23 - k;
            end

            norm_man_a = man_a << shift_a;
            norm_man_b = man_b << shift_b;
            norm_exp_a = exp_a - $signed({5'b0, shift_a});
            norm_exp_b = exp_b - $signed({5'b0, shift_b});

            // 4. Divide with 46 fractional bits so binary point sits at bit 46 (matches post_processor)
            dividend   = {norm_man_a, 46'b0};
            quotient   = dividend / {46'b0, norm_man_b};
            rem        = dividend % {46'b0, norm_man_b};

            exp_out    = norm_exp_a - norm_exp_b + 10'sd127;
            man_out    = quotient[47:0];
            sticky_out = (rem != 70'd0);
        end
    end
endmodule