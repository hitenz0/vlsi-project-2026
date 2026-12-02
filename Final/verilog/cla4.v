`timescale 1ns/1ps
module cla4(input [3:0] a, b, input cin, output [3:0] sum, output cout);
wire [3:0] p, q, g;
wire [4:0] c;
assign p = a ^ b;
assign q = a | b;
assign g = a & b;
assign c[0] = cin;
assign c[1] = g[0] | (q[0] & cin);
assign c[2] = g[1] | (q[1] & g[0]) | (q[1] & q[0] & cin);
assign c[3] = g[2] | (q[2] & g[1]) | (q[2] & q[1] & g[0])
            | (q[2] & q[1] & q[0] & cin);
assign c[4] = g[3] | (q[3] & g[2]) | (q[3] & q[2] & g[1])
            | (q[3] & q[2] & q[1] & g[0]) | (q[3] & q[2] & q[1] & q[0] & cin);
assign sum = p ^ c[3:0];
assign cout = c[4];
endmodule

module cla4_registered(input clk, input [3:0] a, b, input cin,
                       output reg [3:0] sum, output reg cout);
reg [3:0] ar, br;
reg cr;
wire [3:0] s;
wire c;
cla4 core(ar, br, cr, s, c);
always @(posedge clk) begin
    ar <= a;
    br <= b;
    cr <= cin;
    sum <= s;
    cout <= c;
end
endmodule
