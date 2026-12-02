`timescale 1ns/1ps
// Boolean Spartan-7: always-running 1 MHz clock and automatic Cin.
module simple_cla4_top(
    input clk_100mhz,
    input [7:0] sw,
    output [15:0] led,
    output [3:0] servo
);
// Synchronize switches to the board clock.
(* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [7:0] meta=0;
(* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [7:0] synced=0;
always @(posedge clk_100mhz) begin
    meta <= sw;
    synced <= meta;
end

// Toggle every 50 board cycles: 100 MHz / 100 = 1 MHz.
reg [5:0] count=0;
(* KEEP="TRUE" *) reg div_clk=0;
always @(posedge clk_100mhz) begin
    if(count==49) begin
        count <= 0;
        div_clk <= ~div_clk;
    end else count <= count+1'b1;
end
wire adder_clk;
BUFG clock_buffer(.I(div_clk),.O(adder_clk));

// Cin changes once each microsecond. Its full square-wave period is 2 us.
reg cin_auto=0;
always @(posedge adder_clk) cin_auto <= ~cin_auto;

wire [3:0] sum;
wire cout;
cla4_registered adder(
    .clk(adder_clk),.a(synced[3:0]),.b(synced[7:4]),
    .cin(cin_auto),
    .sum(sum),.cout(cout)
);

// Dedicated clock-forwarding register for the scope clock output.
ODDR #(.DDR_CLK_EDGE("SAME_EDGE"),.INIT(1'b0),.SRTYPE("SYNC"))
    clock_to_scope(.Q(servo[0]),.C(adder_clk),.CE(1'b1),
                   .D1(1'b1),.D2(1'b0),.R(1'b0),.S(1'b0));
assign servo[1]=cin_auto;
assign servo[2]=cout;
assign servo[3]=sum[3];

// LED11/12 indicate always-enabled clock/automatic Cin; not frequency counters.
assign led={3'b000,1'b1,1'b1,6'b000000,cout,sum};
endmodule
