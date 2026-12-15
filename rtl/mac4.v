`timescale 1ns/1ps
// New reference implementation based on report section 2.5.5; not original RTL.
module mac4(input wire clk, rst, en, clear,
 input wire signed [3:0] A, W,
 output reg signed [31:0] ACC);
 wire signed [7:0] product = A * W;
 always @(posedge clk) begin
  if (rst || clear) ACC <= 32'sd0;
  else if (en) ACC <= ACC + {{24{product[7]}},product};
 end
endmodule
