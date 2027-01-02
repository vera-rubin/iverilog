// Check that an unnamed fork with a single branch still works in an automatic
// function. A fork with join or join_any in a function is not standard, but
// Icarus accepts it.

module test;

  reg failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d). '%s' expected %0d, got %0d", `__LINE__, \
               `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  `define check_real(val, exp) \
    if ((val) != (exp)) begin \
      $display("FAILED(%0d). '%s' expected %g, got %g", `__LINE__, \
               `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function automatic int int_join(input int a);
    int tmp;
    fork
      begin
        tmp = a * 2;
        int_join = tmp + 1;
      end
    join
  endfunction

  function automatic real real_join_any(input real a);
    fork
      real_join_any = a + 0.5;
    join_any
  endfunction

  function automatic int fact_join(input int n);
    fork
      if (n <= 1) fact_join = 1;
      else fact_join = n * fact_join(n - 1);
    join
  endfunction

  function automatic real fact_join_any(input int n);
    fork
      if (n <= 1) fact_join_any = 1.0;
      else fact_join_any = n * fact_join_any(n - 1);
    join_any
  endfunction

  int in;
  wire [31:0] out;
  assign out = fact_join(in);

  initial begin
    `check(int_join(4), 9);
    `check_real(real_join_any(1.0), 1.5);
    `check(fact_join(5), 120);
    `check_real(fact_join_any(5), 120.0);

    in = 4;
    #1;
    `check(out, 24);

    if (!failed) begin
      $display("PASSED");
    end
  end

endmodule
