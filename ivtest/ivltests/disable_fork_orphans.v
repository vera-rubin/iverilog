// Check that disable fork ends all the descendants of the process, also those
// that are left by a process that has finished, and no other process. Check
// that wait fork still waits for the child processes only. Check disable by
// name for processes that have a parent or not.

module test;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d). '%s' expected %0d, got %0d", `__LINE__, \
               `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  int res, res2, child, other;
  time start;
  event go, never;

  // This process is not a descendant of the one that does disable fork.
  always @(go) fork
    begin
      fork
        #3 other = other + 1;
      join_none
    end
    #0;
  join

  // A branch starts a process and ends. The process must not survive the
  // disable fork.
  `define disable_in_parent(second, join_x) \
    res = 0; \
    fork \
      begin \
        fork \
          #3 res = 1; \
        join_none \
      end \
      second \
    join_x \
    #1 disable fork; \
    #5; \
    `check(res, 0)

  // The same with an inner join_any.
  `define disable_join_any(second, join_x) \
    res = 0; \
    fork \
      begin \
        fork \
          #3 res = 1; \
          #1; \
        join_any \
      end \
      second \
    join_x \
    #1 disable fork; \
    #5; \
    `check(res, 0)

  // Two levels of processes that are finished.
  `define disable_two_levels(second, join_x) \
    res = 0; \
    res2 = 0; \
    fork \
      begin \
        fork \
          begin \
            fork \
              #4 res = 1; \
              @(never) res = 2; \
            join_none \
            #1; \
          end \
          #4 res2 = 1; \
        join_none \
      end \
      second \
    join_x \
    #2 disable fork; \
    -> never; \
    #5; \
    `check(res, 0) \
    `check(res2, 0)

  // One process ends before the disable fork, the other does not.
  `define disable_later(second, join_x) \
    res = 0; \
    res2 = 0; \
    fork \
      begin \
        fork \
          #1 res = 1; \
          #3 res2 = 1; \
        join_none \
      end \
      second \
    join_x \
    #2 disable fork; \
    `check(res, 1) \
    #5; \
    `check(res2, 0)

  // The parent waits for its child, but not for what a branch left.
  `define wait_in_parent(inner_join) \
    start = $time; \
    res = 0; \
    child = 0; \
    fork \
      #2 child = 1; \
    join_none \
    fork \
      begin \
        fork \
          #5 res = 1; \
          #0; \
        inner_join \
      end \
      #0; \
    join \
    wait fork; \
    `check($time - start, 64'd2) \
    `check(child, 1) \
    `check(res, 0) \
    #5; \
    `check(res, 1)

  task start_process;
    fork
      #4 res = 1;
    join_none
  endtask

  task disable_in_task;
    fork
      begin
        start_process;
      end
      #0;
    join
    #1 disable fork;
  endtask

  initial begin
    #1 -> go;
    `disable_in_parent(, join)
    `disable_in_parent(, join_any)
    `disable_in_parent(#0;, join)
    `disable_in_parent(#0;, join_any)
    `disable_join_any(, join)
    `disable_join_any(#0;, join)
    `check(other, 1)

    -> go;
    `disable_two_levels(, join)
    `disable_two_levels(#0;, join)
    `disable_two_levels(#0;, join_any)
    `disable_later(, join)
    `disable_later(#0;, join)
    `check(other, 2)

    `wait_in_parent(join_none)
    `wait_in_parent(join_any)

    // The task does the disable fork for the processes that it started.
    res = 0;
    disable_in_task;
    #5;
    `check(res, 0)

    // The task and the named block have finished.
    res = 0;
    res2 = 0;
    start_process;
    begin : block
      int delay;
      delay = 3;
      fork
        #delay res2 = 1;
      join_none
      #0;
    end
    #1 disable fork;
    #5;
    `check(res, 0)
    `check(res2, 0)

    // The disable fork in a child does not reach the processes of the parent.
    res = 0;
    res2 = 0;
    fork
      begin
        fork
          #3 res = 1;
        join_none
      end
      #0;
    join
    fork
      begin
        fork
          begin
            fork
              #3 res2 = 1;
            join_none
          end
          #0;
        join
        #1 disable fork;
      end
      #0;
    join
    #5;
    `check(res, 1)
    `check(res2, 0)

    // Disable a process that waits in a join and has a detached child that
    // also waits in a join.
    res = 0;
    fork
      begin
        fork
          begin
            fork
              #2;
              #3;
            join
            res = 1;
          end
        join_none
        fork
          #2;
          #3;
        join
        res = 2;
      end
    join_none
    #1 disable fork;
    #5;
    `check(res, 0)

    // Disable processes by name when the process that started them is finished,
    // or finishes later.
    res = 0;
    res2 = 0;
    fork
      begin
        fork : left
          #3 res = 1;
          begin
            start_process;
            @(never) res2 = 1;
          end
        join_none
      end
      #0;
    join
    #1 disable left;
    `check(res, 0)
    #1 disable fork;
    -> never;
    #5;
    `check(res, 0)
    `check(res2, 0)
    fork
      begin
        fork : right
          #2 res = 1;
          begin
            start_process;
            @(never) res2 = 1;
          end
        join_none
        #1 disable right;
      end
      #0;
    join
    #2 disable fork;
    -> never;
    #5;
    `check(res, 0)
    `check(res2, 0)

    // Disable a child by name. That must not end a join that waits for others,
    // and a wait fork must not wait for it.
    start = $time;
    fork : watchdog
      #9 res = 1;
    join_none
    fork
      begin
        #1 disable watchdog;
        #2;
      end
      #0;
    join
    `check($time - start, 64'd3)
    wait fork;
    `check($time - start, 64'd3)
    fork
      #2 disable watchdog;
      begin : watchdog_2
        #9 res = 1;
      end
      #1 disable watchdog_2;
    join_none
    wait fork;
    `check($time - start, 64'd5)
    `check(res, 0)

    if (!failed) begin
      $display("PASSED");
    end
  end

endmodule
