`timescale 1ns/1ps
// Boolean Spartan-7: always-running 1 MHz clock and automatic Cin.
module simple_servo_top(
    input clk_100mhz,
    input [15:0] sw,
    input mode_button,
    output [15:0] led,
    output [3:0] servo
);
// Synchronize switches and the held SIMD button to the board clock.
(* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [16:0] meta=0;
(* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [16:0] synced=0;
always @(posedge clk_100mhz) begin
    meta <= {mode_button,sw};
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

wire [7:0] sum;
wire cout,lower_cout;
simd8_registered adder(
    .clk(adder_clk),.a(synced[7:0]),.b(synced[15:8]),
    .cin(cin_auto),.simd_mode(synced[16]),
    .sum(sum),.cout(cout),.low_cout(lower_cout)
);

// Dedicated clock-forwarding register for the scope clock output.
ODDR #(.DDR_CLK_EDGE("SAME_EDGE"),.INIT(1'b0),.SRTYPE("SYNC"))
    clock_to_scope(.Q(servo[0]),.C(adder_clk),.CE(1'b1),
                   .D1(1'b1),.D2(1'b0),.R(1'b0),.S(1'b0));
assign servo[1]=cin_auto;
assign servo[2]=cout;
assign servo[3]=sum[7];

// LED11/12 indicate always-enabled clock/automatic Cin; not frequency counters.
assign led={3'b000,1'b1,1'b1,synced[16],cout,lower_cout,sum};
endmodule
