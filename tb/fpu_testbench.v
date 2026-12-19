`timescale 1ns/1ps
module fpu_testbench #(parameter CHECK = 1, parameter A_CAPACITY = 65536);
    reg clk = 0;
    always #5 clk = ~clk; // 2ns cycle
    reg rst = 1;
    reg [31:0] a, b;
    reg [1:0] op;

    wire [31:0] result;
    wire nan, inf, zero, overflow, underflow, inexact;
    wire [37:0] actual = {result, nan, inf, zero, overflow, underflow, inexact};

    fpu_top dut(
        .clk(clk), .rst(rst), .op_a(a), .op_b(b), .opcode(op),
        .result(result), .f_nan(nan), .f_inf(inf), .f_zero(zero),
        .f_overflow(overflow), .f_underflow(underflow), .f_inexact(inexact)
    );

    reg check_enabled;
    reg [32767:0] input_path, expected_path, actual_path, wave_path;
    integer input_file, expected_file, actual_file, chars, expected_chars;
    integer loaded = 0;
    integer count = 0, failed = 0, limit = 0;
    integer i, seen [0:3];
    reg [1023:0] line, expected_line;
    reg [65:0] stimulus;
    reg [65:0] input_memory [0:A_CAPACITY-1];
    reg [37:0] expected;


    task read_stimulus(input integer row);
        if ((chars != 69 && chars != 70) || $sscanf(line,"%b",stimulus) != 1 || (^stimulus === 1'bx))
            begin $display("Invalid stimulus at row %0d",row); $finish_and_return(1); end
    endtask

    task run_vector;
        begin
            @(negedge clk);
            {a, b, op} = stimulus;
            @(posedge clk);
            // Sample after post_processor commits its nonblocking assignments.
            #1;
            seen[op] = seen[op] + 1;

            if (check_enabled)
                $fdisplay(actual_file,"%032b_%b_%b_%b_%b_%b_%b",
                          result,nan,inf,zero,overflow,underflow,inexact);

            if ((^actual === 1'bx) || (check_enabled && actual !== expected)) begin
                failed = failed + 1;
                if (failed <= 20) begin
                    if (check_enabled) $display("FAIL row=%0d op=%b a=%h b=%h expected=%h/%b actual=%h/%b",
                        count, op, a, b, expected[37:6], expected[5:0], result, actual[5:0]);
                    else $display("X/Z row=%0d op=%b a=%h b=%h", count, op, a, b);
                end
            end
        end
    endtask

    initial begin
        {a, b, op} = 66'b0;
        check_enabled = CHECK;
        if (!$value$plusargs("INPUT=%s", input_path)) begin
            if (check_enabled) input_path = "tests/test_A.txt";
            else input_path = "tests/test_B.txt";
        end
        if (!$value$plusargs("EXPECTED=%s", expected_path)) expected_path = "tests/output_A.txt";
        if (!$value$plusargs("ACTUAL=%s", actual_path)) actual_path = "build/actual_A.txt";
        if ($value$plusargs("LIMIT=%d", limit) && limit < 1) begin $display("LIMIT must be positive"); $finish_and_return(1); end
        if ($value$plusargs("VCD=%s", wave_path)) begin
            $dumpfile(wave_path);
            // Depth zero includes every descendant of the FPU instance.
            $dumpvars(0, dut);
        end
        input_file = $fopen(input_path, "r");
        if (!input_file) begin $display("Cannot open %s",input_path); $finish_and_return(1); end
        if (check_enabled) begin
            expected_file = $fopen(expected_path, "r");
            if (!expected_file) begin $display("Cannot open %s",expected_path); $finish_and_return(1); end
            chars = $fgets(line, input_file);
            while (chars != 0) begin
                if (loaded == A_CAPACITY) begin $display("A input exceeds memory capacity %0d",A_CAPACITY); $finish_and_return(1); end
                read_stimulus(loaded + 1);
                input_memory[loaded] = stimulus;
                loaded = loaded + 1;
                chars = $fgets(line, input_file);
            end
            $fclose(input_file);
            if (loaded == 0) begin $display("Empty input"); $finish_and_return(1); end
            if (actual_path == input_path || actual_path == expected_path)
                begin $display("ACTUAL must be a separate file"); $finish_and_return(1); end
            actual_file = $fopen(actual_path, "w");
            if (!actual_file) begin $display("Cannot open %s",actual_path); $finish_and_return(1); end
        end

        $display("Loaded %0d stimuli into A memory, taking %0tns",loaded, $time);

        for (i = 0; i < 4; i = i + 1) begin
            seen[i] = 0;
        end
        repeat (2) @(negedge clk);
        rst = 0;
        if (check_enabled) begin
            while (count < loaded && (limit == 0 || count < limit)) begin
                stimulus = input_memory[count];
                count = count + 1;
                expected_chars = $fgets(expected_line, expected_file);
                if ((expected_chars != 45 && expected_chars != 46) || $sscanf(expected_line,"%b",expected) != 1 || (^expected === 1'bx))
                    begin $display("Missing or invalid expected output at row %0d",count); $finish_and_return(1); end
                run_vector();
            end
            $fclose(actual_file);
            if (count == loaded && $fgets(expected_line,expected_file) != 0)
                begin $display("Extra expected output after row %0d", count); $finish_and_return(1); end
            $fclose(expected_file);
        end else begin
            chars = $fgets(line, input_file);
            while (chars != 0 && (limit == 0 || count < limit)) begin
                count = count + 1;
                read_stimulus(count);
                run_vector();
                if (limit == 0 || count < limit) chars = $fgets(line, input_file);
            end
            $fclose(input_file);
        end
        if (count == 0) begin $display("Empty input"); $finish_and_return(1); end
        $display("SUMMARY mode=%s vectors=%0d failed=%0d sampled_cycles=%0d",
                 check_enabled ? "A" : "B", count, failed, count);
        for (i = 0; i < 4; i = i + 1)
            if (seen[i]) $display("OP=%0d n=%0d", i, seen[i]);
        if (failed) begin $display("Verification failed"); $finish_and_return(1); end
        $finish;
    end
endmodule


