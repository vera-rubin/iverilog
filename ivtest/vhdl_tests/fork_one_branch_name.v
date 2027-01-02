// A named block in an unnamed fork with a single branch still gives its name
// to the process. The gold file is the translation.

module fork_one_branch_name;
  reg clk, q;

  always
    fork
      @(posedge clk)
        fork
          begin : worker
            q <= 1'b1;
          end
        join_any
    join

  initial begin
    clk = 0;
    #1 clk = 1;
  end
endmodule
