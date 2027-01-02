// Check that the VHDL target reports a fork that it cannot translate, with the
// location. The translation stops at the first error, so there is one test for
// each kind of fork.

module test;
  reg a, b;

  `ifndef NAME
    `define NAME
  `endif

  initial fork `NAME
    a = 1;
  `ifdef TWO_BRANCHES
    b = 1;
  `endif
  `JOIN

  // Only a named fork with join can be translated to Verilog-95.
  initial #1 if (a === 1'b1) $display("PASSED");

endmodule
