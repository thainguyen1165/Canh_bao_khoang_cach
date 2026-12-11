`timescale 1ns/1ps
module tb_obstacle_warning;
    parameter integer CLK_MHZ = 1;
    reg clk = 0, rst = 1, sample_ready = 0, sample_valid = 0;
    reg [15:0] distance_m = 0, speed_kmh = 0;
    wire led_green, led_yellow, led_red, buzzer, brake, valid, result_ready;
    wire [1:0] level;
    integer passed = 0;
    always #(500 / CLK_MHZ) clk = ~clk;
    obstacle_warning #(.CLK_MHZ(CLK_MHZ)) dut (.*);

    task check;
        input integer speed, distance;
        input good;
        input [1:0] expected;
        input expected_brake;
        reg [3:0] lights;
        begin
            @(negedge clk);
            speed_kmh = speed; distance_m = distance;
            sample_ready = 1; sample_valid = good;
            @(negedge clk);
            case(expected)
                0: lights = 4'b1000;
                1: lights = 4'b0100;
                2: lights = 4'b0011;
                3: lights = 4'b0110;
            endcase
            if (level !== expected || valid !== (expected != 3) ||
                brake !== expected_brake || result_ready !== 1 ||
                {led_green, led_yellow, led_red, buzzer} !== lights)
                $fatal(1, "speed=%0d distance=%0d level=%0d brake=%b", speed, distance, level, brake);
            sample_ready = 0;
            // Unaccepted input changes must not alter the previous result.
            distance_m = 400; speed_kmh = 0;
            @(negedge clk);
            if (result_ready !== 0 || level !== expected || brake !== expected_brake)
                $fatal(1, "Result pulse/holding failed");
            passed = passed + 1;
        end
    endtask

    task band;
        input integer speed, safe_d, red_d, brake_d;
        input inclusive_red;
        begin
            check(speed, safe_d + 1, 1, 0, 0);
            check(speed, safe_d, 1, 0, 0);
            check(speed, safe_d - 1, 1, 1, 0);
            check(speed, red_d + 1, 1, 1, 0);
            check(speed, red_d, 1, inclusive_red ? 2 : 1, 0);
            check(speed, red_d - 1, 1, 2, 0);
            check(speed, brake_d + 1, 1, 2, 0);
            check(speed, brake_d, 1, 2, 0);
            check(speed, brake_d - 1, 1, 2, 1);
            check(speed, 0, 1, 2, 1);
        end
    endtask

    initial begin
        $dumpfile("build/obstacle_warning.vcd");
        $dumpvars(0, tb_obstacle_warning);
        repeat (3) @(negedge clk);
        if ({level, valid, brake, result_ready} !== {2'd3, 3'b000})
            $fatal(1, "Reset failed");
        rst = 0;
        band(0, 35, 20, 10, 1);
        band(60, 35, 20, 10, 1);
        band(79, 35, 20, 10, 1);
        band(80, 55, 40, 30, 1);
        band(99, 55, 40, 30, 1);
        band(100, 75, 45, 35, 0);
        band(120, 75, 45, 35, 0);
        band(300, 75, 45, 35, 0);
        check(60, 25, 1, 1, 0);
        check(80, 25, 1, 2, 1);
        check(100, 5, 0, 3, 0);
        check(100, 401, 1, 3, 0);
        check(301, 20, 1, 3, 0);
        check(100, 400, 1, 0, 0);
        check(100, 5, 1, 2, 1);
        rst = 1;
        @(negedge clk);
        if (brake !== 0 || valid !== 0 || level !== 3)
            $fatal(1, "Reset during braking failed");
        $display("PASS: %0d scenarios at %0d MHz plus reset checks", passed, CLK_MHZ);
        $finish;
    end
    initial begin
        #1_000_000;
        $fatal(1, "Watchdog expired");
    end
endmodule
