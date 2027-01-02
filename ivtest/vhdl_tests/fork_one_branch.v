// An unnamed fork with a single branch is translated as that branch, if the
// parent waits for it.

module fork_one_branch;
  reg [7:0] a, b;
  reg clk, rst, q;

  // This must still be recognised as a flip-flop with asynchronous reset.
  always @(posedge clk or posedge rst)
    fork
      if (rst) q <= 1'b0;
      else q <= 1'b1;
    join

  initial begin
    clk = 0;
    rst = 1;
    a = 0;
    b = 0;
    fork
      #2 a = 1;
    join
    b = a;
    #1;
    if (b !== 1) begin
      $display("FAILED join");
      $finish;
    end
    if (q !== 1'b0) begin
      $display("FAILED reset");
      $finish;
    end
    rst = 0;
    fork
      begin
        #2 a = 2;
        #2 a = a + 1;
      end
    join_any
    b = a;
    clk = 1;
    #1;
    if (b !== 3) begin
      $display("FAILED join_any");
      $finish;
    end
    if (q !== 1'b1) begin
      $display("FAILED clock");
      $finish;
    end
    $display("PASSED");
  end
endmodule
