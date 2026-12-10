module unpacker(
    // receive float32 operand a & b
    input wire [31:0] op_a,
    input wire [31:0] op_b,

    // output sign bits of a and b
    output wire sign_a,
    output wire sign_b,

    // output 10-bit signed exponents of a and b
    output wire signed [9:0] exp_a,
    output wire signed [9:0] exp_b,

    // output 24-bit significands of a and b
    output wire [23:0] man_a,
    output wire [23:0] man_b,

    // output flags about a and b float types, flags of an operand are mutually exclusive (if one is on then the others cannot be on)
    output wire a_nan,
    output wire a_inf,
    output wire a_zero,
    output wire a_norm,
    output wire a_sub,

    output wire b_nan,
    output wire b_inf,
    output wire b_zero,
    output wire b_norm,
    output wire b_sub
);
    // split the float32s into sign bits, exponents, and mantissas
    assign sign_a = op_a[31];
    wire [7:0] pre_exp_a = op_a[30:23];
    wire [22:0] frac_a = op_a[22:0]; // FIXED: added [22:0] width and changed slice from [23:0] to [22:0]

    assign sign_b = op_b[31];
    wire [7:0] pre_exp_b = op_b[30:23];
    wire [22:0] frac_b = op_b[22:0]; // FIXED: added [22:0] width and changed slice from [23:0] to [22:0]

    // determine the float types and assign appropriate flags
    wire    exp_a_full = &pre_exp_a,
            exp_a_zero = ~|pre_exp_a, // first 2 conditions are mutually exclusive
            man_a_nzero = |frac_a,

            exp_b_full = &pre_exp_b,
            exp_b_zero = ~|pre_exp_b,
            man_b_nzero = |frac_b;

    assign a_norm = !(exp_a_full || exp_a_zero);
    assign a_zero = exp_a_zero && !man_a_nzero;
    assign a_sub = exp_a_zero && man_a_nzero;
    assign a_inf = exp_a_full && !man_a_nzero;
    assign a_nan = exp_a_full && man_a_nzero;

    assign b_norm = !(exp_b_full || exp_b_zero);
    assign b_zero = exp_b_zero && !man_b_nzero;
    assign b_sub = exp_b_zero && man_b_nzero;
    assign b_inf = exp_b_full && !man_b_nzero;
    assign b_nan = exp_b_full && man_b_nzero;

    // restore the hidden leading bit based on whether the float is a normal (bit = 1) or a subnormal (bit = 0)
    assign man_a = {a_norm, frac_a}; // man_a = a_norm ++ frac_a
    assign man_b = {b_norm, frac_b};

    // adjust exponent to 1 if subnormal, otherwise widen from 8-bit to 10-bit signed
    assign exp_a = a_sub ? 10'sd1 : $signed({2'b00, pre_exp_a});
    assign exp_b = b_sub ? 10'sd1 : $signed({2'b00, pre_exp_b});


endmodule