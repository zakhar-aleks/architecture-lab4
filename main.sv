`timescale 1ns/1ps

module gate_and (
  input  wire a, b,
  output wire y
);
  and G (y, a, b);
endmodule

module gate_or (
  input  wire a, b,
  output wire y
);
  or G (y, a, b);
endmodule

module gate_not (
  input  wire a,
  output wire y
);
  not G (y, a);
endmodule

module gate_nand (
  input  wire a, b,
  output wire y
);
  nand G (y, a, b);
endmodule

module gate_nor (
  input  wire a, b,
  output wire y
);
  nor G (y, a, b);
endmodule

module gate_xor (
  input  wire a, b,
  output wire y
);
  wire w1, w2, w3;
  gate_nand U1 (.a(a), .b(b),   .y(w1));
  gate_nand U2 (.a(a), .b(w1),  .y(w2));
  gate_nand U3 (.a(b), .b(w1),  .y(w3));
  gate_nand U4 (.a(w2), .b(w3), .y(y));
endmodule

module mux2 (
  input  wire a, b, sel,
  output wire y
);
  wire nsel, w1, w2;
  gate_not U1 (.a(sel), .y(nsel));
  gate_and U2 (.a(a), .b(nsel), .y(w1));
  gate_and U3 (.a(b), .b(sel),  .y(w2));
  gate_or  U4 (.a(w1), .b(w2), .y(y));
endmodule

module dmux2 (
  input  wire x, sel,
  output wire a, b
);
  wire nsel;
  gate_not U1 (.a(sel), .y(nsel));
  gate_and U2 (.a(x), .b(nsel), .y(a));
  gate_and U3 (.a(x), .b(sel),  .y(b));
endmodule

module decoder2_4 (
  input  wire en, a, b,
  output wire d0, d1, d2, d3
);
  wire na, nb, e_a, e_na;
  gate_not U1 (.a(a), .y(na));
  gate_not U2 (.a(b), .y(nb));
  gate_and U3 (.a(en), .b(a),  .y(e_a));
  gate_and U4 (.a(en), .b(na), .y(e_na));
  gate_and U5 (.a(e_na), .b(nb), .y(d0));
  gate_and U6 (.a(e_na), .b(b),  .y(d1));
  gate_and U7 (.a(e_a),  .b(nb), .y(d2));
  gate_and U8 (.a(e_a),  .b(b),  .y(d3));
endmodule

module comparator_bit (
  input  wire a, b,
  input  wire cin_gt, cin_eq, cin_lt,
  output wire gt, eq, lt
);
  wire na, nb, ab, nAnB, eqbit, aGTb, aLTb, w_gt, w_lt;

  gate_not U1 (.a(a), .y(na));
  gate_not U2 (.a(b), .y(nb));
  gate_and U3  (.a(a),  .b(b),  .y(ab));
  gate_and U4  (.a(na), .b(nb), .y(nAnB));
  gate_or  U5  (.a(ab), .b(nAnB), .y(eqbit));
  gate_and U6  (.a(a),  .b(nb), .y(aGTb));
  gate_and U7  (.a(na), .b(b),  .y(aLTb));
  gate_and U8  (.a(eqbit), .b(cin_gt), .y(w_gt));
  gate_and U9  (.a(eqbit), .b(cin_lt), .y(w_lt));
  gate_or  U10 (.a(aGTb), .b(w_gt), .y(gt));
  gate_or  U11 (.a(aLTb), .b(w_lt), .y(lt));
  gate_and U12 (.a(cin_eq), .b(eqbit), .y(eq));
endmodule

module comparator #(
  parameter int N = 4
) (
  input  wire [N-1:0] a, b,
  output wire         gt,
  output wire         eq,
  output wire         lt
);
  wire [N:0] c_gt, c_eq, c_lt;
  assign c_gt[0] = 1'b0;
  assign c_eq[0] = 1'b1;
  assign c_lt[0] = 1'b0;

  genvar i;
  generate
    for (i = 0; i < N; i++) begin : slice
      comparator_bit U (
        .a(a[i]), .b(b[i]),
        .cin_gt(c_gt[i]), .cin_eq(c_eq[i]), .cin_lt(c_lt[i]),
        .gt(c_gt[i+1]), .eq(c_eq[i+1]), .lt(c_lt[i+1])
      );
    end
  endgenerate

  assign gt = c_gt[N];
  assign eq = c_eq[N];
  assign lt = c_lt[N];
endmodule

module tb_combinational;

  logic a, b;
  logic sel;
  logic x;
  logic en, ia, ib;
  logic [3:0] A, B;

  wire y_not, y_and, y_or, y_nand, y_nor, y_xor;
  wire y_mux, qa, qb, d0, d1, d2, d3;
  wire c_gt, c_eq, c_lt;

  int errors = 0;

  gate_and              D_AND  (.a(a),   .b(b), .y(y_and));
  gate_or               D_OR   (.a(a),   .b(b), .y(y_or));
  gate_not              D_NOT  (.a(a),           .y(y_not));
  gate_nand             D_NAND (.a(a),   .b(b), .y(y_nand));
  gate_nor              D_NOR  (.a(a),   .b(b), .y(y_nor));
  gate_xor              D_XOR  (.a(a),   .b(b), .y(y_xor));
  mux2                  D_MUX  (.a(a),   .b(b), .sel(sel), .y(y_mux));
  dmux2                 D_DMUX (.x(x),   .sel(sel), .a(qa), .b(qb));
  decoder2_4            D_DEC  (.en(en), .a(ia), .b(ib),
                               .d0(d0), .d1(d1), .d2(d2), .d3(d3));
  comparator #(.N(4))   D_CMP  (.a(A), .b(B),
                               .gt(c_gt), .eq(c_eq), .lt(c_lt));

  task automatic check(input string name, input logic got, input logic exp);
    if (got !== exp) begin
      errors++;
      $display("[FAIL] %s : got=%b expected=%b", name, got, exp);
    end
  endtask

  initial begin : main
    $display("+---+---+-----+-----+-----+------+------+-----+");
    $display("| a | b | NOT | AND | OR  | NAND | NOR  | XOR |");
    $display("+---+---+-----+-----+-----+------+------+-----+");
    for (int i = 0; i < 4; i++) begin
      a = i[1];
      b = i[0];
      #10;
      $display("| %b | %b |  %b  |  %b  |  %b  |  %b   |  %b   |  %b  |",
               a, b, y_not, y_and, y_or, y_nand, y_nor, y_xor);
      check("NOT",  y_not, ~a);
      check("AND",  y_and, a & b);
      check("OR",   y_or,  a | b);
      check("NAND", y_nand, ~(a & b));
      check("NOR",  y_nor, ~(a | b));
      check("XOR",  y_xor, a ^ b);
    end

    for (int i = 0; i < 8; i++) begin
      a = i[2]; b = i[1]; sel = i[0];
      #10;
      check("MUX2", y_mux, sel ? b : a);
    end

    for (int i = 0; i < 4; i++) begin
      x = i[1]; sel = i[0];
      #10;
      check("DMUX.a", qa, x & ~sel);
      check("DMUX.b", qb, x &  sel);
    end

    for (int i = 0; i < 8; i++) begin
      en = i[2]; ia = i[1]; ib = i[0];
      #10;
      check("DEC.d0", d0, en & ~ia & ~ib);
      check("DEC.d1", d1, en & ~ia &  ib);
      check("DEC.d2", d2, en &  ia & ~ib);
      check("DEC.d3", d3, en &  ia &  ib);
    end

    for (int i = 0; i < 16; i++) begin
      for (int j = 0; j < 16; j++) begin
        A = i[3:0];
        B = j[3:0];
        #1;
        check("CMP.gt", c_gt, (A > B));
        check("CMP.eq", c_eq, (A == B));
        check("CMP.lt", c_lt, (A < B));
      end
    end

    if (errors == 0)
      $display("ALL TESTS PASSED");
    else
      $display("TESTS FAILED: %0d error(s)", errors);
    $finish;
  end

endmodule