// Check that the branch of a fork with a single branch is a process of its
// own for disable fork and wait fork, as it is with more branches.

module test;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d). '%s' expected %0d, got %0d", `__LINE__, \
               `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  int parent, branch, left;
  int res1, res2;
  time start;

  // In the branch, disable fork only reaches the processes of the branch.
  `define disable_in_branch(join_x) \
    parent = 0; \
    branch = 0; \
    fork \
      #3 parent = 1; \
    join_none \
    fork \
      begin \
        fork \
          #3 branch = 1; \
        join_none \
        #1 disable fork; \
      end \
    join_x \
    #5; \
    `check(parent, 1) \
    `check(branch, 0)

  // In the parent, disable fork also reaches a process that the finished
  // branch left.
  `define disable_in_parent(join_x) \
    parent = 0; \
    left = 0; \
    fork \
      #3 parent = 1; \
    join_none \
    fork \
      begin \
        fork \
          #3 left = 1; \
        join_none \
      end \
    join_x \
    #1 disable fork; \
    #5; \
    `check(parent, 0) \
    `check(left, 0)

  // In the branch, wait fork only waits for the processes of the branch.
  `define wait_in_branch(join_x) \
    start = $time; \
    fork \
      #5; \
    join_none \
    fork \
      begin \
        fork \
          #2; \
        join_none \
        wait fork; \
      end \
    join_x \
    `check($time - start, 64'd2) \
    wait fork; \
    `check($time - start, 64'd5)

  // In the parent, wait fork only waits for the processes of the parent. The
  // process that the branch left keeps running.
  `define wait_in_parent(join_x) \
    start = $time; \
    left = 0; \
    fork \
      #2; \
    join_none \
    fork \
      begin \
        fork \
          #5 left = 1; \
        join_none \
      end \
    join_x \
    wait fork; \
    `check($time - start, 64'd2) \
    `check(left, 0) \
    #5; \
    `check(left, 1)

  task automatic work(input int delay, output int res);
    int n;
    n = delay;
    fork
      begin
        #delay disable fork;
        n = n + 10;
      end
    join_any
    res = n;
  endtask

  initial begin
    `disable_in_branch(join)
    `disable_in_branch(join_any)

    `disable_in_parent(join)
    `disable_in_parent(join_any)

    `wait_in_branch(join)
    `wait_in_branch(join_any)
    `wait_in_parent(join)
    `wait_in_parent(join_any)

    // Disable a process that waits for its only branch and has a detached child
    // that also waits for its only branch.
    left = 0;
    fork
      begin
        fork
          begin
            fork
              #5;
            join
            left = 1;
          end
        join_none
        fork
          #5;
        join
        left = 2;
      end
    join_none
    #1 disable fork;
    #5;
    `check(left, 0)

    // Disable a child by name while the parent waits for the branch.
    start = $time;
    fork : watchdog
      #9 left = 1;
    join_none
    fork
      begin
        #1 disable watchdog;
        #2;
      end
    join
    `check($time - start, 64'd3)
    fork
      #1;
    join
    `check($time - start, 64'd4)
    `check(left, 0)

    // Two activations of an automatic task at the same time.
    parent = 0;
    fork
      #3 parent = 1;
    join_none
    fork
      work(1, res1);
      work(2, res2);
    join
    `check(res1, 11)
    `check(res2, 12)
    #5;
    `check(parent, 1)

    if (!failed) begin
      $display("PASSED");
    end
  end

endmodule
