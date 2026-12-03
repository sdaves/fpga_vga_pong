module Hack_Memory (
    input  wire        i_Clk,
    input  wire [15:0] i_Data,
    input  wire        i_Load,
    input  wire [14:0] i_Addr,
    input  wire [3:0]  i_Switches,
    input  wire        i_Frame_Tick,
    output wire [15:0] o_Data,
    output reg  [7:0]  o_SevenSeg = 8'h00,
    output reg  [3:0]  o_LEDs     = 4'h0,
    output wire [9:0]  o_Paddle_L,
    output wire [9:0]  o_Paddle_R,
    output wire [9:0]  o_Ball_X,
    output wire [9:0]  o_Ball_Y
);
    reg [15:0] r_RAM [0:1023];
    reg [15:0] r_RAM_Out;

    wire w_Sel_RAM    = (i_Addr[14:10] == 5'b00000); // 0x0000 - 0x03FF
    wire w_Sel_Out    = (i_Addr == 15'h4000);         // 0x4000 (Display)
    wire w_Sel_PL     = (i_Addr == 15'h4001);         // 0x4001 (Left paddle Y)
    wire w_Sel_PR     = (i_Addr == 15'h4002);         // 0x4002 (Right paddle Y)
    wire w_Sel_Reset  = (i_Addr == 15'h4005);         // 0x4005 (Reset Pong)
    wire w_Sel_Kbd    = (i_Addr == 15'h6000);         // 0x6000 (debounced buttons)
    wire w_Sel_Events = (i_Addr == 15'h6001);         // 0x6001 (press events)
    wire w_Sel_Frame  = (i_Addr == 15'h6002);         // 0x6002 (VGA frame count)
    wire w_Sel_Score  = (i_Addr == 15'h6003);         // 0x6003 (packed Pong score)
    wire w_Sel_Over   = (i_Addr == 15'h6004);         // 0x6004 (Pong game over)

    // Pong paddle positions written by the CPU.
    reg [15:0] r_Paddle_L = 16'd200;
    reg [15:0] r_Paddle_R = 16'd200;
    reg [7:0]  r_Frame_Count = 8'd0;

    wire [9:0] w_Ball_X, w_Ball_Y;
    wire [3:0] w_Score_P1, w_Score_P2;
    wire [7:0] w_Score_Packed;
    wire       w_Game_Over;
    wire       w_Reset_Game = i_Load && w_Sel_Reset;

    Pong_Engine pong_engine (
        .i_Clk(i_Clk), .i_Reset(1'b0), .i_Frame_Tick(i_Frame_Tick),
        .i_Reset_Game(w_Reset_Game),
        .i_Paddle_L(r_Paddle_L[9:0]), .i_Paddle_R(r_Paddle_R[9:0]),
        .o_Ball_X(w_Ball_X), .o_Ball_Y(w_Ball_Y),
        .o_Score_P1(w_Score_P1), .o_Score_P2(w_Score_P2),
        .o_Score_Packed(w_Score_Packed), .o_Game_Over(w_Game_Over)
    );

    // Debounced buttons and sticky press events. A press sets the matching
    // bit in r_Button_Events; software clears it by writing 1s to 0x6001.
    wire [3:0] w_Debounced;
    reg  [3:0] r_Debounced_Prev = 4'b0000;
    reg  [3:0] r_Button_Events  = 4'b0000;
    wire [3:0] w_Button_Pressed = w_Debounced & ~r_Debounced_Prev;
    wire [3:0] w_Event_Clear_Data =
        (i_Load && w_Sel_Events) ? i_Data[3:0] : 4'b0000;

    Debounce_Buttons debounce_buttons (
        .i_Clk(i_Clk), .i_Buttons(i_Switches), .o_Buttons(w_Debounced)
    );

    always @(posedge i_Clk) begin
        if (i_Load && w_Sel_RAM)
            r_RAM[i_Addr[9:0]] <= i_Data;
        r_RAM_Out <= r_RAM[i_Addr[9:0]];

        if (i_Load && w_Sel_Out) begin
            o_SevenSeg <= i_Data[7:0];
            o_LEDs     <= i_Data[11:8];
        end

        if (i_Load && w_Sel_PL) r_Paddle_L <= i_Data;
        if (i_Load && w_Sel_PR) r_Paddle_R <= i_Data;

        if (i_Frame_Tick)
            r_Frame_Count <= r_Frame_Count + 8'd1;

        r_Debounced_Prev <= w_Debounced;
        // Keep a press captured in the same cycle that software clears events.
        r_Button_Events  <= (r_Button_Events & ~w_Event_Clear_Data) |
                            w_Button_Pressed;
    end

    assign o_Paddle_L = r_Paddle_L[9:0];
    assign o_Paddle_R = r_Paddle_R[9:0];
    assign o_Ball_X   = w_Ball_X;
    assign o_Ball_Y   = w_Ball_Y;

    assign o_Data = w_Sel_Kbd    ? {12'b0, w_Debounced}     :
                    w_Sel_Events ? {12'b0, r_Button_Events} :
                    w_Sel_Frame  ? {8'b0, r_Frame_Count}    :
                    w_Sel_Score  ? {8'b0, w_Score_Packed}   :
                    w_Sel_Over   ? {15'b0, w_Game_Over}     :
                                   r_RAM_Out;
endmodule
