`timescale 1ns/1ps
// INT8 MAC reference implementation reconstructed from the project report appendix.
// Verify against the original source before treating as the submitted RTL.
module mac8 (
    input wire clk,
    input wire rst,
    input wire en,
    input wire clear,
    input wire signed [7:0] A,
    input wire signed [7:0] W,
    output reg signed [31:0] ACC
);
    wire signed [15:0] product;
    assign product = A * W;
    always @(posedge clk) begin
        if (rst || clear)
            ACC <= 32'sd0;
        else if (en)
            ACC <= ACC + {{16{product[15]}}, product};
    end
endmodule
