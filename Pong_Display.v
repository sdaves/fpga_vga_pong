module Pong_Display (
    input  wire       i_Clk,
    input  wire       i_Reset,
    input  wire       i_Active,
    input  wire [9:0] i_X,
    input  wire [9:0] i_Y,
    input  wire [9:0] i_Paddle_L,
    input  wire [9:0] i_Paddle_R,
    input  wire [9:0] i_Ball_X,
    input  wire [9:0] i_Ball_Y,
    input  wire       i_Frame_Tick,
    output reg  [2:0] o_Red,
    output reg  [2:0] o_Green,
    output reg  [2:0] o_Blue
);
    localparam PADDLE_H = 80;
    localparam LEFT_X   = 40;
    localparam RIGHT_X  = 592;
    localparam BORDER   = 4;
    localparam H_ACTIVE = 640;
    localparam V_ACTIVE = 480;
    // Index of the border's highest pixel block, e.g. BORDER=4 -> X_LAST=159.
    localparam EDGE_SHIFT = $clog2(BORDER);
    localparam [7:0] X_LAST = (H_ACTIVE >> EDGE_SHIFT) - 1;
    localparam [7:0] Y_LAST = (V_ACTIVE >> EDGE_SHIFT) - 1;

    // Positions are latched on vsync so a mid-frame CPU write cannot tear
    // a paddle or the ball across the screen.
    reg [9:0] r_Paddle_L = 10'd200;
    reg [9:0] r_Paddle_R = 10'd200;
    reg [9:0] r_Ball_X   = 10'd316;
    reg [9:0] r_Ball_Y   = 10'd240;

    always @(posedge i_Clk) begin
        if (i_Reset) begin
            r_Paddle_L <= 10'd200;
            r_Paddle_R <= 10'd200;
            r_Ball_X   <= 10'd316;
            r_Ball_Y   <= 10'd240;
        end else if (i_Frame_Tick) begin
            r_Paddle_L <= i_Paddle_L;
            r_Paddle_R <= i_Paddle_R;
            r_Ball_X   <= i_Ball_X;
            r_Ball_Y   <= i_Ball_Y;
        end
    end

    // Unsigned subtraction range checks: if the pixel is before the object,
    // the subtraction wraps to a large value and the comparison is false.
    wire [9:0] w_DX_Ball = i_X - r_Ball_X;
    wire [9:0] w_DY_Ball = i_Y - r_Ball_Y;
    wire [9:0] w_DY_L    = i_Y - r_Paddle_L;
    wire [9:0] w_DY_R    = i_Y - r_Paddle_R;

    wire w_Left_Col  = (i_X >= LEFT_X)  && (i_X < LEFT_X + 8);
    wire w_Right_Col = (i_X >= RIGHT_X) && (i_X < RIGHT_X + 8);
    wire w_Left_Row  = (w_DY_L < PADDLE_H);
    wire w_Right_Row = (w_DY_R < PADDLE_H);
    wire w_Ball_Col  = (w_DX_Ball < 8);
    wire w_Ball_Row  = (w_DY_Ball < 8);

    wire w_Left_Paddle  = w_Left_Col  && w_Left_Row;
    wire w_Right_Paddle = w_Right_Col && w_Right_Row;
    wire w_Ball         = w_Ball_Col  && w_Ball_Row;

    // A static frame around the active area gives capture/scaling devices a
    // constant bounding box, so they do not keep re-guessing the game size as
    // the sprites move. It is drawn on every active pixel of the outer edge.
    // Comparing the border-block index keeps this to a few LUTs per axis.
    wire w_Border = (i_X[9:EDGE_SHIFT] == 0) || (i_X[9:EDGE_SHIFT] == X_LAST) ||
                    (i_Y[9:EDGE_SHIFT] == 0) || (i_Y[9:EDGE_SHIFT] == Y_LAST);

    wire w_Pixel = w_Border || w_Left_Paddle || w_Right_Paddle || w_Ball;

    always @(*) begin
        if (i_Active && w_Pixel) begin
            o_Red   = 3'b111;
            o_Green = 3'b111;
            o_Blue  = 3'b111;
        end else begin
            o_Red   = 3'b000;
            o_Green = 3'b000;
            o_Blue  = 3'b000;
        end
    end
endmodule
