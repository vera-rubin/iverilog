// Check that combinations of method qualifiers that are not allowed are
// errors.

module test;

  class C;
    static virtual function int f1();
      return 1;
    endfunction

    virtual static task t1();
    endtask

    local protected function int f2();
      return 1;
    endfunction

    protected virtual local task t2();
    endtask

    rand function int f3();
      return 1;
    endfunction

    extern static virtual function int f4();

    randc task t3();
    endtask

    // The message does not depend on the order.
    virtual rand function int f5();
      return 1;
    endfunction

    rand virtual function int f6();
      return 1;
    endfunction

    extern local protected task t4();

    static static function int f7();
      return 1;
    endfunction

    virtual virtual task t5();
    endtask

    extern protected virtual protected function int f8();

    pure virtual protected function int f9();
    pure virtual local task t6();

    // These are errors too, not only unsupported.
    pure virtual static function int f10();
    pure virtual local protected task t7();
    pure virtual protected protected function int f11();
  endclass

  // A constructor has the same checks, and cannot be static or virtual.
  class D1;
    local protected function new();
    endfunction
  endclass

  class D2;
    protected static function new();
    endfunction
  endclass

  class D3;
    extern virtual local function new();
  endclass

  class D4;
    extern protected protected function new();
  endclass

  // These are not methods, so there must be no message about methods.
  class P;
    rand var int x;
    local protected var int y;
  endclass

  function int C::f4();
    return 1;
  endfunction

  task C::t4();
  endtask

  function int C::f8();
    return 1;
  endfunction

  function D3::new();
  endfunction

  function D4::new();
  endfunction

  initial $display("FAILED");

endmodule
