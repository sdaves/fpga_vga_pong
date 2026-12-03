module Hack_Top (
    input  wire i_Clk,
    input  wire i_Switch_1, i_Switch_2, i_Switch_3, i_Switch_4,
    output wire o_LED_1, o_LED_2, o_LED_3, o_LED_4,
    output wire o_Segment1_A, o_Segment1_B, o_Segment1_C, o_Segment1_D,
    output wire o_Segment1_E, o_Segment1_F, o_Segment1_G,
    output wire o_Segment2_A, o_Segment2_B, o_Segment2_C, o_Segment2_D,
    output wire o_Segment2_E, o_Segment2_F, o_Segment2_G,
    output wire o_VGA_HSync, o_VGA_VSync,
    output wire o_VGA_R0, o_VGA_R1, o_VGA_R2,
    output wire o_VGA_G0, o_VGA_G1, o_VGA_G2,
    output wire o_VGA_B0, o_VGA_B1, o_VGA_B2
);
    // 2-bit divider gives a ~6.25 MHz CPU tick (25 MHz / 4). The Hack CPU
    // needs one idle clock between PC updates for the synchronous ROM/RAM.
    reg [1:0] r_Div = 2'd0;
    always @(posedge i_Clk) r_Div <= r_Div + 2'd1;
    wire w_CPU_Enable = (r_Div == 2'd0);

    wire [15:0] w_Instruction, w_InM, w_OutM;
    wire [14:0] w_AddressM, w_PC;
    wire        w_WriteM;
    wire [7:0]  w_SevenSeg;
    wire [3:0]  w_LEDs;

    wire        w_VGA_HSync, w_VGA_VSync, w_VGA_Active, w_Frame_Tick;
    wire [9:0]  w_VGA_X, w_VGA_Y;
    wire [2:0]  w_VGA_R, w_VGA_G, w_VGA_B;
    wire [9:0]  w_Paddle_L, w_Paddle_R, w_Ball_X, w_Ball_Y;

    Hack_ROM rom_inst (
        .i_Clk(i_Clk), .i_Addr(w_PC[11:0]), .o_Data(w_Instruction)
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
        .i_Frame_Tick(w_Frame_Tick),
        .o_Data(w_InM), .o_SevenSeg(w_SevenSeg), .o_LEDs(w_LEDs),
        .o_Paddle_L(w_Paddle_L), .o_Paddle_R(w_Paddle_R),
        .o_Ball_X(w_Ball_X), .o_Ball_Y(w_Ball_Y)
    );

    VGA_Sync vga_sync (
        .i_Clk(i_Clk), .i_Reset(1'b0),
        .o_HSync(w_VGA_HSync), .o_VSync(w_VGA_VSync),
        .o_Active(w_VGA_Active), .o_X(w_VGA_X), .o_Y(w_VGA_Y),
        .o_Frame_Tick(w_Frame_Tick)
    );

    Pong_Display pong_display (
        .i_Clk(i_Clk), .i_Reset(1'b0),
        .i_Active(w_VGA_Active), .i_X(w_VGA_X), .i_Y(w_VGA_Y),
        .i_Paddle_L(w_Paddle_L), .i_Paddle_R(w_Paddle_R),
        .i_Ball_X(w_Ball_X), .i_Ball_Y(w_Ball_Y),
        .i_Frame_Tick(w_Frame_Tick),
        .o_Red(w_VGA_R), .o_Green(w_VGA_G), .o_Blue(w_VGA_B)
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

    assign o_VGA_HSync = w_VGA_HSync;
    assign o_VGA_VSync = w_VGA_VSync;
    assign o_VGA_R0 = w_VGA_R[0];
    assign o_VGA_R1 = w_VGA_R[1];
    assign o_VGA_R2 = w_VGA_R[2];
    assign o_VGA_G0 = w_VGA_G[0];
    assign o_VGA_G1 = w_VGA_G[1];
    assign o_VGA_G2 = w_VGA_G[2];
    assign o_VGA_B0 = w_VGA_B[0];
    assign o_VGA_B1 = w_VGA_B[1];
    assign o_VGA_B2 = w_VGA_B[2];
endmodule
