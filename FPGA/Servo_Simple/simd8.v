`timescale 1ns/1ps
module simd8(input [7:0] a, b, input cin, simd_mode,
             output [7:0] sum, output cout, low_cout);
wire high_cin;
assign high_cin = low_cout & ~simd_mode;
cla4 low(a[3:0], b[3:0], cin, sum[3:0], low_cout);
cla4 high(a[7:4], b[7:4], high_cin, sum[7:4], cout);
endmodule

module simd8_registered(input clk, input [7:0] a, b, input cin, simd_mode,
                        output reg [7:0] sum, output reg cout, low_cout);
reg [7:0] ar, br;
reg cr, mode_r;
wire [7:0] s;
wire c, lc;
simd8 core(ar, br, cr, mode_r, s, c, lc);
always @(posedge clk) begin
    ar <= a;
    br <= b;
    cr <= cin;
    mode_r <= simd_mode;
    sum <= s;
    cout <= c;
    low_cout <= lc;
end
endmodule
