module Hack_Top (
    input  wire i_Clk,
    input  wire i_Switch_1, i_Switch_2, i_Switch_3, i_Switch_4,
    output wire o_LED_1, o_LED_2, o_LED_3, o_LED_4,
    output wire o_Segment1_A, o_Segment1_B, o_Segment1_C, o_Segment1_D,
    output wire o_Segment1_E, o_Segment1_F, o_Segment1_G,
    output wire o_Segment2_A, o_Segment2_B, o_Segment2_C, o_Segment2_D,
    output wire o_Segment2_E, o_Segment2_F, o_Segment2_G
);
    // 8-bit divider gives a ~97.7 kHz CPU tick (25 MHz / 2^8). Combined with
    // the hardware press-event latch this services a button in under 50 ms.
    reg [7:0] r_Div = 8'd0;
    always @(posedge i_Clk) r_Div <= r_Div + 8'd1;
    wire w_CPU_Enable = (r_Div == 8'd0);

    wire [15:0] w_Instruction, w_InM, w_OutM;
    wire [14:0] w_AddressM, w_PC;
    wire        w_WriteM;
    wire [7:0]  w_SevenSeg;
    wire [3:0]  w_LEDs;

    Hack_ROM rom_inst (
        .i_Clk(i_Clk), .i_Addr(w_PC[10:0]), .o_Data(w_Instruction)
    );

    Hack_CPU cpu_inst (
        .i_Clk(i_Clk), .i_Enable(w_CPU_Enable), .i_Reset(1'b0),
        .i_InM(w_InM), .i_Instruction(w_Instruction),
        .o_OutM(w_OutM), .o_WriteM(w_WriteM),
        .o_AddressM(w_AddressM), .o_PC(w_PC)
    );

    Hack_Memory mem_inst (
        .i_Clk(i_Clk), .i_Data(w_OutM), .i_Load(w_WriteM),
        .i_Addr(w_AddressM),
        .i_Switches({i_Switch_4, i_Switch_3, i_Switch_2, i_Switch_1}),
        .o_Data(w_InM), .o_SevenSeg(w_SevenSeg), .o_LEDs(w_LEDs)
    );

    assign {o_LED_4, o_LED_3, o_LED_2, o_LED_1} = w_LEDs;

    Binary_To_7Seg seg1 (
        .i_Binary_Num(w_SevenSeg[7:4]),
        .o_Seg({o_Segment1_A, o_Segment1_B, o_Segment1_C, o_Segment1_D,
                o_Segment1_E, o_Segment1_F, o_Segment1_G})
    );

    Binary_To_7Seg seg2 (
        .i_Binary_Num(w_SevenSeg[3:0]),
        .o_Seg({o_Segment2_A, o_Segment2_B, o_Segment2_C, o_Segment2_D,
                o_Segment2_E, o_Segment2_F, o_Segment2_G})
    );
endmodule
