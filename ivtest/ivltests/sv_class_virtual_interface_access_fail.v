// Check that the qualifiers before a virtual interface property are used. A
// local or protected one is not accessible outside the class.

interface bus;
  int val;
endinterface

module test;

  bus b();

  class C;
    protected virtual bus vif_prot;
    local virtual bus vif_local;
    protected static virtual bus vif_prot_static;
  endclass

  class D extends C;
    function void set(virtual bus v);
      vif_local = v;
    endfunction
  endclass

  virtual bus v;
  C c;
  D d;

  initial begin
    c = new;
    d = new;
    d.set(b);
    c.vif_prot = b;
    c.vif_local = b;
    C::vif_prot_static = b;
    v = c.vif_prot;
    v = C::vif_prot_static;
    $display("FAILED");
  end

endmodule
