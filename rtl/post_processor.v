module post_processor(
    input wire clk,
    input wire rst,

    // unnormalized result from the arithmetic modules
    input  wire               sign_in,
    input  wire signed [9:0]  exp_in,
    input  wire        [47:0] man_in,
    input  wire               sticky_in,

    // result type decided by the arithmetic modules
    input  wire               in_nan,
    input  wire               in_inf,
    input  wire               in_zero,

    // final float32 result
    output wire        [31:0] result,

    // status flags (describe the FINAL result)
    output wire               out_nan,
    output wire               out_inf,
    output wire               out_zero,
    output wire               out_overflow,
    output wire               out_underflow,
    output wire               out_inexact
);

    
    // 1. Tree-based leading zero detector (LZD) on man_in    
    wire [63:0] lzd_in = {man_in, 16'b0};

    wire [31:0] v0;  wire [31:0] p0;   
    wire [15:0] v1;  wire [31:0] p1;   
    wire [7:0]  v2;  wire [23:0] p2;   
    wire [3:0]  v3;  wire [15:0] p3;   
    wire [1:0]  v4;  wire [9:0]  p4;   
    wire        v5;  wire [5:0]  p5;  

    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : lvl0
            assign v0[i] = lzd_in[2*i+1] | lzd_in[2*i];
            assign p0[i] = ~lzd_in[2*i+1];
        end
        for (i = 0; i < 16; i = i + 1) begin : lvl1
            assign v1[i]        = v0[2*i+1] | v0[2*i];
            assign p1[2*i +: 2] = v0[2*i+1] ? {1'b0, p0[2*i+1]} : {1'b1, p0[2*i]};
        end
        for (i = 0; i < 8; i = i + 1) begin : lvl2
            assign v2[i]        = v1[2*i+1] | v1[2*i];
            assign p2[3*i +: 3] = v1[2*i+1] ? {1'b0, p1[2*(2*i+1) +: 2]}
                                            : {1'b1, p1[2*(2*i)   +: 2]};
        end
        for (i = 0; i < 4; i = i + 1) begin : lvl3
            assign v3[i]        = v2[2*i+1] | v2[2*i];
            assign p3[4*i +: 4] = v2[2*i+1] ? {1'b0, p2[3*(2*i+1) +: 3]}
                                            : {1'b1, p2[3*(2*i)   +: 3]};
        end
        for (i = 0; i < 2; i = i + 1) begin : lvl4
            assign v4[i]        = v3[2*i+1] | v3[2*i];
            assign p4[5*i +: 5] = v3[2*i+1] ? {1'b0, p3[4*(2*i+1) +: 4]}
                                            : {1'b1, p3[4*(2*i)   +: 4]};
        end
    endgenerate

    assign v5 = v4[1] | v4[0];
    assign p5 = v4[1] ? {1'b0, p4[9:5]} : {1'b1, p4[4:0]};

    wire [5:0] lz       = p5;       // number of leading zeros of man_in
    wire       man_zero = ~v5;      // man_in == 0

    
    // 2. Normalize: shift left by lz so the leading 1 sits at bit 47.
    wire [47:0] man_norm = man_in << lz;

    wire signed [11:0] exp_ext = exp_in;               
    wire signed [11:0] lz_s    = {6'b0, lz};
    wire signed [11:0] exp_adj = exp_ext + 12'sd1 - lz_s;

    
    // 3. Subnormal handling: if exp_adj <= 0 the result is below the
    wire sub_path = (exp_adj <= 12'sd0);

    wire signed [11:0] rshift_s = 12'sd1 - exp_adj;
    wire [5:0] rshift = (rshift_s > 12'sd63) ? 6'd63 : rshift_s[5:0];

    wire [47:0] man_shr   = man_norm >> rshift;
    wire [47:0] lost_mask = ~(48'hFFFF_FFFF_FFFF << rshift);
    wire        lost_bits = sub_path & (|(man_norm & lost_mask));

    wire [47:0] man_work = sub_path ? man_shr : man_norm;

   
    // 4. Round to nearest, ties to even
    wire [23:0] keep   = man_work[47:24];
    wire        guard  = man_work[23];
    wire        sticky = (|man_work[22:0]) | lost_bits | sticky_in;

    wire inexact_raw = guard | sticky;
    wire round_up    = guard & (sticky | keep[0]);      

    wire [24:0] rounded = {1'b0, keep} + {24'b0, round_up};

    
    // 5. Final exponent
    wire               carry     = sub_path ? rounded[23] : rounded[24];
    wire signed [11:0] exp_base  = sub_path ? 12'sd0 : exp_adj;
    wire signed [11:0] exp_final = exp_base + (carry ? 12'sd1 : 12'sd0);

    wire overflow = (exp_final >= 12'sd255);

    // IEEE 754 tininess after rounding (unbounded exponent range, RNE):
    // Only not tiny if exp_adj == 0 and the 24-bit normalized significand rounds up to 2^-126.
    wire not_tiny_after_round = (exp_adj == 12'sd0) && (&man_norm[47:24]) && man_norm[23];
    wire tiny_after_round     = sub_path && !not_tiny_after_round;

    
    // 6. Select result: NaN > Inf > Zero > overflow > normal/subnormal
    reg [31:0] res;
    reg r_nan, r_inf, r_zero, r_ovf, r_unf, r_inx;

    always @(posedge clk) begin
        res <= 32'b0;
        r_nan <= 1'b0; r_inf <= 1'b0; r_zero <= 1'b0;
        r_ovf <= 1'b0; r_unf <= 1'b0; r_inx  <= 1'b0;

        if (rst) begin
            // execute no logic and skip the entire module
        end else if (in_nan) begin
            res   <= 32'h7FC0_0000;                     
            r_nan <= 1'b1;
        end else if (in_inf) begin
            res   <= {sign_in, 8'hFF, 23'b0};
            r_inf <= 1'b1;
        end else if (in_zero || man_zero) begin
            res    <= {sign_in, 31'b0};
            r_zero <= 1'b1;
        end else if (overflow) begin
            res   <= {sign_in, 8'hFF, 23'b0};           // round-to-nearest -> Inf
            r_inf <= 1'b1;
            r_ovf <= 1'b1;
            r_inx <= 1'b1;
        end else begin
            res    <= {sign_in, exp_final[7:0], rounded[22:0]};
            r_zero <= (exp_final == 12'sd0) && (rounded[22:0] == 23'b0);
            r_unf  <= tiny_after_round & inexact_raw;   // tiny after rounding AND inexact
            r_inx  <= inexact_raw;
        end
    end

    assign result           = res;
    assign out_nan          = r_nan;
    assign out_inf          = r_inf;
    assign out_zero         = r_zero;
    assign out_overflow     = r_ovf;
    assign out_underflow    = r_unf;
    assign out_inexact      = r_inx;

endmodule