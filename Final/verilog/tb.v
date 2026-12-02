`timescale 1ns/1ps
module tb;
reg clk = 0;
always #5 clk = ~clk;
reg [7:0] a = 0, b = 0;
reg cin = 0, mode = 0;
wire [3:0] s4, rs4;
wire c4, rc4;
wire [7:0] s8, rs8;
wire c8, lc, rc8, rlc;
cla4 u4(a[3:0], b[3:0], cin, s4, c4);
simd8 u8(a, b, cin, mode, s8, c8, lc);
cla4_registered r4(clk, a[3:0], b[3:0], cin, rs4, rc4);
simd8_registered r8(clk, a, b, cin, mode, rs8, rc8, rlc);
integer i, j, k, m, checks4 = 0, checks8 = 0, regchecks = 0;
reg [4:0] e4, lo, hi;
reg [8:0] e8;
reg [4:0] pending4;
reg [8:0] pending8;
reg pendinglc;
reg [4:0] next4;
reg [8:0] next8;
reg nextlc;
reg enable = 1, valid = 0;

function [8:0] expected8;
input [7:0] x, y;
input ci, md;
reg [4:0] l, h;
begin
    l = {1'b0,x[3:0]} + {1'b0,y[3:0]} + ci;
    h = {1'b0,x[7:4]} + {1'b0,y[7:4]} + (md ? 1'b0 : l[4]);
    expected8 = {h[4],h[3:0],l[3:0]};
end
endfunction

always @(posedge clk) begin
    if (enable) begin
        next4 = {1'b0,a[3:0]} + {1'b0,b[3:0]} + cin;
        next8 = expected8(a,b,cin,mode);
        lo = {1'b0,a[3:0]} + {1'b0,b[3:0]} + cin;
        nextlc = lo[4];
        #1;
        if (valid) begin
            if ({rc4,rs4} !== pending4 || {rc8,rs8} !== pending8 || rlc !== pendinglc)
                $fatal(1,"Registered mismatch at time %0t",$time);
            regchecks = regchecks + 1;
        end
        pending4 = next4;
        pending8 = next8;
        pendinglc = nextlc;
        valid = 1;
    end else valid = 0;
end

initial begin
    `ifdef POST_SYNTH
    $dumpfile("waveforms/post_synth_demo.vcd");
`else
    $dumpfile("waveforms/cla_demo.vcd");
`endif
    $dumpvars(0,tb);
    // Short waveforms first: carry propagation, generation, mode changes.
    for (i=0; i<512; i=i+1) begin
        @(negedge clk);
        if (i<8) begin
            case(i)
                0: begin a=8'h0f; b=0; cin=0; mode=0; end
                1: begin a=8'h0f; b=0; cin=1; mode=0; end
                2: begin a=8'hff; b=0; cin=1; mode=0; end
                3: begin a=8'hff; b=0; cin=1; mode=1; end
                4: begin a=8'h0f; b=1; cin=0; mode=1; end
                5: begin a=8'h88; b=8'h88; cin=0; mode=1; end
                6: begin a=8'haa; b=8'h55; cin=1; mode=0; end
                7: begin a=0; b=0; cin=0; mode=0; end
            endcase
        end else begin
            a = i;
            b = (i*73) ^ (i>>1);
            cin = i>>1;
            mode = i;
        end
        if (i==10) $dumpoff;
    end
    repeat(2) @(negedge clk);
    enable = 0;
    for (i=0; i<16; i=i+1)
        for (j=0; j<16; j=j+1)
            for (k=0; k<2; k=k+1) begin
                a=i; b=j; cin=k; #1;
                e4 = i+j+k;
                if ({c4,s4} !== e4) $fatal(1,"CLA4 mismatch: %0d %0d %0d",i,j,k);
                checks4=checks4+1;
            end
    for (m=0; m<2; m=m+1)
        for (i=0; i<256; i=i+1)
            for (j=0; j<256; j=j+1)
                for (k=0; k<2; k=k+1) begin
                    a=i; b=j; cin=k; mode=m; #1;
                    e8=expected8(a,b,cin,mode);
                    lo = (i&15)+(j&15)+k;
                    if ({c8,s8} !== e8 || lc !== lo[4])
                        $fatal(1,"SIMD8 mismatch: %0d %0d %0d mode %0d",i,j,k,m);
                    checks8=checks8+1;
                end
    $display("PASS: CLA4 %0d exhaustive cases; SIMD8 %0d exhaustive cases; registered comparisons %0d",checks4,checks8,regchecks);
    $finish;
end
endmodule
