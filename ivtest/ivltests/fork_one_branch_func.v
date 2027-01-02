// Check that an unnamed fork with a single branch still works in a static
// function. A fork with join or join_any in a function is not standard, but
// Icarus accepts it. Also check that a join_any with a single branch waits for
// that branch, and that such forks can be translated to Verilog-95.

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

  function int int_join(input int a);
    fork
      int_join = a + 1;
    join
  endfunction

  function int int_join_any(input int a);
    fork
      int_join_any = a + 2;
    join_any
  endfunction

  function real real_join(input real a);
    fork
      real_join = a + 0.5;
    join
  endfunction

  function real real_join_any(input real a);
    fork
      real_join_any = a + 1.5;
    join_any
  endfunction

  int in, done;
  wire [31:0] out_join, out_join_any;
  assign out_join = int_join(in);
  assign out_join_any = int_join_any(in);

  initial begin
    `check(int_join(4), 5);
    `check(int_join_any(4), 6);
    `check_real(real_join(1.0), 1.5);
    `check_real(real_join_any(1.0), 2.5);

    in = 7;
    #1;
    `check(out_join, 8);
    `check(out_join_any, 9);

    done = 0;
    fork
      #1 done = 1;
    join_any
    `check(done, 1);

    do
      fork
        begin : body
          #1 done = done + 1;
        end
      join_any
    while (done < 4);
    `check(done, 4);

    do
      fork
        begin : join_body
          #1 done = done + 1;
        end
      join
    while (done < 6);
    `check(done, 6);

    // The else belongs to the outer if.
    for (in = 0; in < 4; in = in + 1) begin
      done = 0;
      if (in[1])
        fork
          if (in[0]) done = 1;
        join
      else done = 2;
      `check(done, in[1] ? in[0] : 2);
      done = 0;
      if (in[1])
        fork
          if (in[0]) done = 1;
        join_any
      else done = 2;
      `check(done, in[1] ? in[0] : 2);
    end

    if (!failed) begin
      $display("PASSED");
    end
  end

endmodule
