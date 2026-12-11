`timescale 1ns/1ps
module tb_obstacle_gui;
    reg clk = 0, rst = 1, sample_ready = 0, sample_valid = 0;
    reg [15:0] distance_m, speed_kmh;
    integer distance_arg, speed_arg, no_data;
    wire led_green, led_yellow, led_red, buzzer, brake, valid, result_ready;
    wire [1:0] level;
    always #500 clk = ~clk;
    obstacle_warning #(.CLK_MHZ(1)) dut (.*);
    initial begin
        if (!$value$plusargs("distance_m=%d", distance_arg) || distance_arg < 0 || distance_arg > 400)
            $fatal(1, "distance_m must be 0..400");
        if (!$value$plusargs("speed_kmh=%d", speed_arg) || speed_arg < 0 || speed_arg > 300)
            $fatal(1, "speed_kmh must be 0..300");
        if (!$value$plusargs("no_data=%d", no_data)) no_data = 0;
        repeat (5) @(negedge clk);
        rst = 0;
        distance_m = distance_arg;
        speed_kmh = speed_arg;
        sample_valid = no_data == 0;
        sample_ready = 1;
        @(negedge clk);
        $display("RESULT %0d %b %b %b %b %b %b", level, valid,
                 led_green, led_yellow, led_red, buzzer, brake);
        $finish;
    end
    initial begin
        #100_000;
        $fatal(1, "No result");
    end
endmodule
