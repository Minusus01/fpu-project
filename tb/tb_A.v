// compile: iverilog -grelative-include -o ./build/fpu_a.vvp ./rtl/fpu_top.v ./tb/tb_A.v
`timescale 1ns/1ps

module tb_A #(parameter A_CAPACITY = 65536);
    reg clk = 0;
    always #5 clk = ~clk;

    reg rst = 1;
    reg [31:0] a, b;
    reg [1:0] op;
    wire [31:0] result;
    wire nan, inf, zero, overflow, underflow, inexact;
    wire [37:0] actual = {result, nan, inf, zero, overflow, underflow, inexact};

    fpu_top dut (
        .clk(clk), .rst(rst), .op_a(a), .op_b(b), .opcode(op),
        .result(result), .f_nan(nan), .f_inf(inf), .f_zero(zero),
        .f_overflow(overflow), .f_underflow(underflow), .f_inexact(inexact)
    );

    reg [32767:0] input_path, expected_path, actual_path, wave_path;
    reg [1023:0] line;
    reg [65:0] stimulus;
    reg [65:0] input_memory [0:A_CAPACITY-1];
    reg [37:0] expected;
    integer input_file, expected_file, actual_file, chars;
    integer loaded = 0;
    integer count = 0;
    integer failed = 0;
    integer limit = 0;
    integer i, seen [0:3];

    initial begin
        {a, b, op} = 66'b0;
        if (!$value$plusargs("INPUT=%s", input_path)) input_path = "tests/test_A.txt";
        if (!$value$plusargs("EXPECTED=%s", expected_path)) expected_path = "tests/output_A.txt";
        if (!$value$plusargs("ACTUAL=%s", actual_path)) actual_path = "build/actual_A.txt";
        if (!$value$plusargs("VCD=%s", wave_path)) wave_path = "build/fpu_A.vcd";
        if ($value$plusargs("LIMIT=%d", limit) && limit < 1) begin
            $display("LIMIT must be positive");
            $finish_and_return(1);
        end
        if (actual_path == input_path || actual_path == expected_path ||
            wave_path == input_path || wave_path == expected_path || wave_path == actual_path) begin
            $display("ACTUAL and VCD must be separate files from each other and the reference data");
            $finish_and_return(1);
        end

        input_file = $fopen(input_path, "r");
        if (!input_file) begin
            $display("Cannot open input %0s", input_path);
            $finish_and_return(1);
        end
        chars = $fgets(line, input_file);
        while (chars != 0) begin
            if (loaded == A_CAPACITY) begin
                $display("A input exceeds memory capacity %0d", A_CAPACITY);
                $finish_and_return(1);
            end
            if ((chars != 69 && chars != 70) ||
                $sscanf(line, "%b", stimulus) != 1 || (^stimulus === 1'bx)) begin
                $display("Invalid stimulus at row %0d", loaded + 1);
                $finish_and_return(1);
            end
            input_memory[loaded] = stimulus;
            loaded = loaded + 1;
            chars = $fgets(line, input_file);
        end
        $fclose(input_file);
        if (loaded == 0) begin
            $display("Empty input");
            $finish_and_return(1);
        end

        expected_file = $fopen(expected_path, "r");
        if (!expected_file) begin
            $display("Cannot open expected output %0s", expected_path);
            $finish_and_return(1);
        end
        actual_file = $fopen(actual_path, "w");
        if (!actual_file) begin
            $display("Cannot open actual output %0s", actual_path);
            $finish_and_return(1);
        end

        $display("Loaded %0d stimuli into A memory", loaded);
        $dumpfile(wave_path);
        // Depth zero records the entire FPU hierarchy, including its submodules.
        $dumpvars(0, dut);

        for (i = 0; i < 4; i = i + 1) begin
            seen[i] = 0;
        end
        repeat (2) @(negedge clk);
        rst = 0;
        while (count < loaded && (limit == 0 || count < limit)) begin
            stimulus = input_memory[count];
            count = count + 1;
            chars = $fgets(line, expected_file);
            if ((chars != 45 && chars != 46) ||
                $sscanf(line, "%b", expected) != 1 || (^expected === 1'bx)) begin
                $display("Missing or invalid expected output at row %0d", count);
                $finish_and_return(1);
            end

            @(negedge clk);
            {a, b, op} = stimulus;
            @(posedge clk);
            // Sample after post_processor updates its registered outputs.
            #1;
            seen[op] = seen[op] + 1;
            $fdisplay(actual_file, "%032b_%b_%b_%b_%b_%b_%b",
                      result, nan, inf, zero, overflow, underflow, inexact);
            if (actual !== expected) begin
                failed = failed + 1;
                if (failed <= 20) begin
                    $display("FAIL row=%0d op=%b a=%h b=%h expected=%h/%b actual=%h/%b",
                             count, op, a, b, expected[37:6], expected[5:0], result, actual[5:0]);
                end
            end
        end
        $fclose(actual_file);
        if (count == loaded && $fgets(line, expected_file) != 0) begin
            $display("Extra expected output after row %0d", count);
            $finish_and_return(1);
        end
        $fclose(expected_file);

        $display("SUMMARY mode=A vectors=%0d failed=%0d sampled_cycles=%0d", count, failed, count);
        for (i = 0; i < 4; i = i + 1) begin
            if (seen[i]) $display("OP=%0d n=%0d", i, seen[i]);
        end
        // Leave the last result visible through the rest of its high clock phase.
        @(negedge clk);
        if (failed) begin
            $display("Verification failed");
            $finish_and_return(1);
        end
        $display("Verification passed");
        $finish;
    end
endmodule
