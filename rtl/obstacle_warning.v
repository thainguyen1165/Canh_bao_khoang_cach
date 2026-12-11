 `timescale 1ns/1ps
// Whole metres and km/h; sample_valid covers both inputs in the same sample.
module obstacle_warning #(parameter integer CLK_MHZ = 50)(
    input wire clk, rst, sample_ready, sample_valid,
    input wire [15:0] distance_m, speed_kmh,
    output wire led_green, led_yellow, led_red, buzzer,
    output reg brake,
    output reg [1:0] level,
    output reg valid, result_ready
);
    localparam [1:0] SAFE = 0, WARNING = 1, DANGER = 2, FAULT = 3;
    wire [15:0] safe_distance = speed_kmh >= 100 ? 75 : speed_kmh >= 80 ? 55 : 35;
    wire [15:0] danger_distance = speed_kmh >= 100 ? 45 : speed_kmh >= 80 ? 40 : 20;
    wire [15:0] brake_distance = speed_kmh >= 100 ? 35 : speed_kmh >= 80 ? 30 : 10;
    // 60/80 danger includes the boundary; 100+ uses strictly below 45 m.
    wire danger = speed_kmh >= 100 ? distance_m < danger_distance
                                         : distance_m <= danger_distance;
    assign led_green = level == SAFE;
    assign led_yellow = level == WARNING || level == FAULT;
    assign led_red = level == DANGER || level == FAULT;
    assign buzzer = level == DANGER;
    always @(posedge clk) begin
        if (rst) begin
            level <= FAULT;
            valid <= 0;
            result_ready <= 0;
            brake <= 0;
        end else begin
            result_ready <= sample_ready;
            if (sample_ready) begin
                valid <= sample_valid && distance_m <= 400 && speed_kmh <= 300;
                brake <= 0;
                if (!sample_valid || distance_m > 400 || speed_kmh > 300)
                    level <= FAULT;
                else begin
                    brake <= distance_m < brake_distance;
                    if (danger) level <= DANGER;
                    else if (distance_m < safe_distance) level <= WARNING;
                    else level <= SAFE;
                end
            end
        end
    end
endmodule
