// Check that a signed vector keeps its sign at a real input port when the
// port gets a buffer for the interconnect delays. The values are worked out
// by hand.

module real_in(input real in);
endmodule

module test;
  reg failed = 1'b0;

  reg signed [7:0] s = -8;
  reg [7:0] u = 248;

  real_in signal_s(.in(s));
  real_in signal_u(.in(u));
  real_in shift_s(.in(s >>> 1));
  real_in shift_u(.in(u >>> 1));

`define CHECK(inst, value) \
  if (inst.in != value) begin \
    $display("FAILED: %s, expected %g, got %g", `"inst`", value, inst.in); \
    failed = 1'b1; \
  end

  initial begin
    #1;
    `CHECK(signal_s, -8.0)
    `CHECK(signal_u, 248.0)
    `CHECK(shift_s, -4.0)
    `CHECK(shift_u, 124.0)
    if (!failed) $display("PASSED");
  end
endmodule
