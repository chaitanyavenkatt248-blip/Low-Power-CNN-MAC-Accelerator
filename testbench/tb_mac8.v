`timescale 1ns/1ps
// Reference self-checking testbench adapted from the project report appendix.
module tb_mac8;
    reg clk = 0, rst = 1, en = 0, clear = 0;
    reg signed [7:0] A = 0, W = 0;
    wire signed [31:0] ACC;
    integer errors = 0;
    mac8 dut (.clk(clk), .rst(rst), .en(en), .clear(clear),
              .A(A), .W(W), .ACC(ACC));
    always #5 clk = ~clk;
    task apply(input signed [7:0] a,
               input signed [7:0] w,
               input signed [31:0] expected);
      begin
        @(negedge clk);
        A = a; W = w;
        @(negedge clk);
        if (ACC !== expected) begin
          errors = errors + 1;
          $display("FAIL A=%0d W=%0d ACC=%0d expected=%0d", a, w, ACC, expected);
        end else $display("PASS A=%0d W=%0d ACC=%0d", a, w, ACC);
      end
    endtask
    initial begin
      $dumpfile("mac8.vcd");
      $dumpvars(0,tb_mac8);
      @(negedge clk);
      rst = 0; en = 1;
      apply(8'sd3,  8'sd2,  32'sd6);
      apply(-8'sd4, 8'sd3, -32'sd6);
      apply(-8'sd2,-8'sd5, 32'sd4);
      apply(8'sd0,  8'sd7,  32'sd4);
      @(negedge clk); en = 0;
      @(negedge clk);
      if (ACC !== 32'sd4) errors = errors + 1;
      clear = 1;
      @(negedge clk);
      if (ACC !== 0) errors = errors + 1;
      $display("Errors: %0d",errors);
      $finish;
    end
endmodule
