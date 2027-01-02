// Check that a signed expression keeps its sign when it is converted to real
// in a continuous assignment or at a port. Each value is compared with the
// value of the same expression in a procedural assignment.

module real_in(input real in, output real out);
  assign out = in;
endmodule

module vec_out(input signed [7:0] in, output signed [7:0] out_s, output [7:0] out_u);
  assign out_s = in;
  assign out_u = in;
endmodule

`define TEST(name, expr) \
  wire real net_``name; \
  wire real port_``name; \
  real var_``name; \
  assign net_``name = expr; \
  real_in inst_``name(.in(expr), .out(port_``name)); \
  always @(check) begin \
    var_``name = expr; \
    if (net_``name != var_``name) begin \
      $display("FAILED: net %s, expected %g, got %g", `"name`", var_``name, net_``name); \
      failed = 1'b1; \
    end \
    if (port_``name != var_``name) begin \
      $display("FAILED: port %s, expected %g, got %g", `"name`", var_``name, port_``name); \
      failed = 1'b1; \
    end \
  end

`define CHECK(net, value) \
  if (net != value) begin \
    $display("FAILED: %s, expected %g, got %g", `"net`", value, net); \
    failed = 1'b1; \
  end

module test;
  reg failed = 1'b0;
  event check;

  reg signed [7:0] s, t;
  reg [7:0] u;
  reg [2:0] n;
  reg c;
  real r;
  reg signed [7:0] mem [0:1];
  struct packed { logic signed [3:0] hi; logic [3:0] lo; } p;

  function automatic real get(input real x);
    get = x;
  endfunction

  function automatic signed [7:0] neg(input signed [7:0] x);
    neg = -x;
  endfunction

  // These are signed.
  `TEST(signal, s)
  `TEST(shift_const, s >>> 1)
  `TEST(shift_var, s >>> n)
  `TEST(shift_left, t << 1)
  `TEST(minus, -s)
  `TEST(invert, ~s)
  `TEST(bit_and, s & t)
  `TEST(add, s + t)
  `TEST(sub, s - t)
  `TEST(mult, s * t)
  `TEST(div, s / t)
  `TEST(mod, s % t)
  `TEST(pow, s ** t)
  `TEST(ternary, c ? s : t)
  `TEST(to_signed, $signed(u))
  `TEST(cast_signed, signed'(u))
  `TEST(cast_size, 4'(s))
  `TEST(concat_signed, $signed({c, n}))
  `TEST(select_signed, $signed(s[3:0]))
  `TEST(word, mem[c])
  `TEST(member, p.hi)
  `TEST(cast_real, real'(s >>> 1))
  `TEST(func_arg, get(-s))
  `TEST(func_result, neg(s))
  // Here one operand is real.
  `TEST(real_left, r + (s >>> 1))
  `TEST(real_right, (s >>> 1) * r)
  `TEST(real_ternary_true, c ? (s >>> 1) : r)
  `TEST(real_ternary_false, c ? r : -s)
  `TEST(real_compare, r < (s >>> 1))
  `TEST(real_div_left, (s >>> 1) / r)
  `TEST(real_div_right, r / (s >>> 1))
  `TEST(real_pow_left, (s >>> 1) ** 2.0)
  `TEST(real_pow_right, 2.0 ** (s >>> 1))
  // These are unsigned.
  `TEST(to_unsigned, $unsigned(s))
  `TEST(cast_unsigned, unsigned'(s))
  `TEST(concat, {s})
  `TEST(select, s[7:4])
  `TEST(member_unsigned, p.lo)
  `TEST(shift_unsigned, u >>> 1)
  `TEST(add_unsigned, s + u)
  `TEST(sub_unsigned, u - n)
  `TEST(div_unsigned, u / n)
  `TEST(mod_unsigned, u % n)
  `TEST(pow_unsigned, u ** n)
  `TEST(ternary_unsigned, c ? s : u)
  `TEST(real_unsigned, $unsigned(s) * r - $unsigned(t))
  `TEST(real_ternary_unsigned, (c ? $unsigned(s) : r) + (c ? r : $unsigned(t)))

  // An operand is also converted when the result drives a vector net.
  wire vec_less = r < (s >>> 1);
  wire signed [15:0] vec_sum = r + (s >>> 1);
  reg signed [15:0] var_sum;

  // The sign of an output port is the sign of its declaration.
  wire real from_s, from_u;
  vec_out inst_vec(.in(s >>> 1), .out_s(from_s), .out_u(from_u));

  integer idx;
  initial begin
    for (idx = 0; idx < 8; idx = idx + 1) begin
      // Cover both values of the sign bit of each operand.
      s = idx[0] ? 8'sh88 : 8'sh35;
      t = idx[1] ? 8'shf3 : 8'sh1a;
      u = idx[2] ? 8'hc8 : 8'h27;
      c = idx[0] ^ idx[1];
      n = idx;
      r = -2.5;
      mem[0] = s;
      mem[1] = t;
      p = u;
      #1;
      ->check;
      #1;
      var_sum = r + (s >>> 1);
      if (vec_less !== (r < (s >>> 1)) || vec_sum !== var_sum) begin
        $display("FAILED: vector net, expected %b %0d, got %b %0d",
                 r < (s >>> 1), var_sum, vec_less, vec_sum);
        failed = 1'b1;
      end
    end

    // Check some results against values that are worked out by hand.
    s = -8;
    u = 248;
    c = 1;
    r = -2.5;
    #1;
    `CHECK(net_shift_const, -4.0)
    `CHECK(port_shift_const, -4.0)
    `CHECK(net_shift_unsigned, 124.0)
    `CHECK(net_minus, 8.0)
    `CHECK(net_to_signed, -8.0)
    `CHECK(net_to_unsigned, 248.0)
    `CHECK(from_s, -4.0)
    `CHECK(from_u, 252.0)
    `CHECK(net_real_left, -6.5)
    `CHECK(net_real_right, 10.0)
    `CHECK(net_real_ternary_true, -4.0)
    `CHECK(net_real_compare, 0.0)
    `CHECK(net_real_div_left, 1.6)
    `CHECK(net_real_div_right, 0.625)
    `CHECK(net_real_pow_left, 16.0)
    `CHECK(net_real_pow_right, 0.0625)
    `CHECK(vec_less, 0)
    `CHECK(vec_sum, -7)

    // The signed and the unsigned operands have the same bits.
    s = -5;
    t = 3;
    u = 251;
    n = 3;
    #1;
    `CHECK(net_sub, -8.0)
    `CHECK(net_sub_unsigned, 248.0)
    `CHECK(net_div, -1.0)
    `CHECK(net_div_unsigned, 83.0)
    `CHECK(net_mod, -2.0)
    `CHECK(net_mod_unsigned, 2.0)
    `CHECK(net_pow, -125.0)
    `CHECK(net_pow_unsigned, 131.0)

    if (!failed) $display("PASSED");
  end
endmodule
