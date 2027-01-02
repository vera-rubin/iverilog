// Check that a method can have more than one qualifier, in any order.

interface bus;
  int val;
endinterface

module test;

  bus b();

  class Base;
    // A qualified virtual interface starts like a qualified virtual method.
    protected virtual bus vif;
    virtual bus vif_plain;
    static virtual bus vif_static;
    protected static virtual bus vif_prot_static;

    // The "after" methods must not get a qualifier of the item before them.
    // They use a property of the object, so they can not be static. Derived
    // has methods with the same names, so they can not be virtual.
    int id = 7;

    function int after_vif();
      return id + 10;
    endfunction

    protected static function int prot_static();
      return 1;
    endfunction

    static protected function int static_prot();
      return 2;
    endfunction

    local static function int local_static();
      return 4;
    endfunction

    static local function int static_local();
      return 8;
    endfunction

    function int after_static();
      return id + 20;
    endfunction

    protected virtual function int prot_virt();
      return 16;
    endfunction

    virtual protected function int virt_prot();
      return 32;
    endfunction

    local virtual function int local_virt();
      return 64;
    endfunction

    virtual local function int virt_local();
      return 512;
    endfunction

    function int after_virtual();
      return id + 30;
    endfunction

    virtual protected task run(output int res);
      res = 1;
    endtask

    protected static task prot_static_task(output int res);
      res = 1;
    endtask

    static local task static_local_task(output int res);
      res = 2;
    endtask

    extern protected static task ext_prot_static_task(output int res);
    extern static local task ext_static_local_task(output int res);

    static task all_static_tasks(output int res);
      int tmp;
      prot_static_task(res);
      static_local_task(tmp);
      res += tmp;
      ext_prot_static_task(tmp);
      res += tmp;
      ext_static_local_task(tmp);
      res += tmp;
    endtask

    static task all_scoped_tasks(output int res);
      int tmp;
      Base::prot_static_task(res);
      Base::static_local_task(tmp);
      res += tmp;
      Base::ext_prot_static_task(tmp);
      res += tmp;
      Base::ext_static_local_task(tmp);
      res += tmp;
    endtask

    extern protected virtual function int ext_prot_virt();
    extern local virtual function int ext_local_virt();
    extern virtual local function int ext_virt_local();
    extern function int ext_after_virtual();
    extern static protected function int ext_static_prot();
    extern function int ext_after_static();
    extern virtual protected task ext_run(output int res);

    static function int all_static();
      return prot_static() + static_prot() + local_static() + static_local()
             + ext_static_prot();
    endfunction

    function int all_virtual();
      return prot_virt() + virt_prot() + local_virt() + virt_local()
             + ext_prot_virt() + ext_local_virt() + ext_virt_local();
    endfunction

    task all_tasks(output int res);
      int tmp;
      run(res);
      ext_run(tmp);
      res += tmp;
    endtask

    function int from_vif();
      vif = b;
      vif_plain = b;
      vif_static = b;
      vif_prot_static = b;
      return vif.val + vif_plain.val + vif_static.val + vif_prot_static.val;
    endfunction
  endclass

  function int Base::ext_prot_virt();
    return 128;
  endfunction

  function int Base::ext_local_virt();
    return 1024;
  endfunction

  function int Base::ext_virt_local();
    return 2048;
  endfunction

  function int Base::ext_after_virtual();
    return id + 40;
  endfunction

  function int Base::ext_static_prot();
    return 256;
  endfunction

  function int Base::ext_after_static();
    return id + 50;
  endfunction

  task Base::ext_run(output int res);
    res = 2;
  endtask

  task Base::ext_prot_static_task(output int res);
    res = 4;
  endtask

  task Base::ext_static_local_task(output int res);
    res = 8;
  endtask

  // Each override must be called through a handle of the base class.
  class Derived extends Base;
    protected virtual function int prot_virt();
      return 1016;
    endfunction

    virtual protected function int virt_prot();
      return 1032;
    endfunction

    protected virtual function int ext_prot_virt();
      return 1128;
    endfunction

    virtual protected task run(output int res);
      res = 10;
    endtask

    protected virtual task ext_run(output int res);
      res = 20;
    endtask

    // These must not be called through a handle of the base class.
    function int after_vif();
      return 1;
    endfunction

    function int after_static();
      return 2;
    endfunction

    function int after_virtual();
      return 3;
    endfunction

    function int ext_after_virtual();
      return 4;
    endfunction

    function int ext_after_static();
      return 5;
    endfunction

    // A subclass can use the protected properties.
    function int from_base_vif();
      return vif.val + vif_prot_static.val;
    endfunction
  endclass

  // A constructor can be local or protected.
  class Protected_new;
    int val;

    protected function new(int v);
      val = v;
    endfunction
  endclass

  class Extern_new extends Protected_new;
    extern local function new(int v);

    static function int make(int v);
      Extern_new obj;
      obj = new(v);
      return obj.val;
    endfunction
  endclass

  function Extern_new::new(int v);
    super.new(v + 1);
  endfunction

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): got %0d, expected %0d", `__LINE__, val, exp); \
      failed = 1'b1; \
    end

  initial begin
    Base base;
    Derived derived;
    int res;

    base = new;
    `check(Base::all_static(), 271)
    `check(base.all_virtual(), 3824)
    base.all_tasks(res);
    `check(res, 3)

    b.val = 21;
    `check(base.from_vif(), 84)

    Base::all_static_tasks(res);
    `check(res, 15)
    res = 0;
    Base::all_scoped_tasks(res);
    `check(res, 15)

    derived = new;
    base = derived;
    `check(base.all_virtual(), 6824)
    base.all_tasks(res);
    `check(res, 30)
    `check(base.after_vif(), 17)
    `check(base.after_static(), 27)
    `check(base.after_virtual(), 37)
    `check(base.ext_after_virtual(), 47)
    `check(base.ext_after_static(), 57)
    `check(derived.from_vif(), 84)
    `check(derived.from_base_vif(), 42)

    `check(Extern_new::make(6), 7)

    if (!failed) $display("PASSED");
  end

endmodule
