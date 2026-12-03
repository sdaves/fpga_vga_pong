module Pong_Engine (
    input  wire        i_Clk,
    input  wire        i_Reset,
    input  wire        i_Frame_Tick,
    input  wire        i_Reset_Game,
    input  wire [9:0]  i_Paddle_L,
    input  wire [9:0]  i_Paddle_R,
    output wire [9:0]  o_Ball_X,
    output wire [9:0]  o_Ball_Y,
    output wire [3:0]  o_Score_P1,
    output wire [3:0]  o_Score_P2,
    output wire [7:0]  o_Score_Packed,
    output wire        o_Game_Over
);
    localparam signed [10:0] START_X = 11'sd316;
    localparam signed [10:0] START_Y = 11'sd240;
    localparam signed [10:0] SPEED_X = 11'sd4;
    localparam signed [10:0] SPEED_Y = 11'sd3;
    localparam signed [10:0] MAX_Y   = 11'sd472;
    localparam        [2:0]  MAX_SPEED_LEVEL = 3'd7;

    reg signed [10:0] r_Ball_X = START_X;
    reg signed [10:0] r_Ball_Y = START_Y;
    reg signed [10:0] r_VX     = SPEED_X;
    reg signed [10:0] r_VY     = -SPEED_Y;
    reg [2:0]         r_Speed_Level = 3'd0;
    reg [3:0]         r_P1     = 4'd0;
    reg [3:0]         r_P2     = 4'd0;
    reg               r_Game_Over = 1'b0;
    reg               r_Phase  = 1'b0;

    // Split the once-per-frame update into two cycles: one cycle advances the
    // ball, the next resolves walls, paddles and goals. This keeps the
    // combinational path well inside the 25 MHz clock period.
    reg signed [10:0] n_Ball_X;
    reg signed [10:0] n_Ball_Y;
    reg signed [10:0] n_VX;
    reg signed [10:0] n_VY;
    reg [2:0]         n_Speed_Level;
    reg [3:0]         n_P1;
    reg [3:0]         n_P2;
    reg               n_Game_Over;

    // Each paddle contact advances one speed level. The table is close to a
    // 10% compound increase per hit and caps at 8/6 px per frame, which still
    // fits inside both paddle collision windows. Level 0 is the serve speed.
    function [3:0] speed_x;
        input [2:0] level;
        begin
            case (level)
                3'd0:    speed_x = 4'd4;
                3'd1:    speed_x = 4'd4;
                3'd2:    speed_x = 4'd5;
                3'd3:    speed_x = 4'd5;
                3'd4:    speed_x = 4'd6;
                3'd5:    speed_x = 4'd7;
                3'd6:    speed_x = 4'd7;
                default: speed_x = 4'd8;
            endcase
        end
    endfunction

    function [3:0] speed_y;
        input [2:0] level;
        begin
            case (level)
                3'd0:    speed_y = 4'd3;
                3'd1:    speed_y = 4'd4;
                3'd2:    speed_y = 4'd4;
                3'd3:    speed_y = 4'd5;
                3'd4:    speed_y = 4'd5;
                3'd5:    speed_y = 4'd5;
                3'd6:    speed_y = 4'd6;
                default: speed_y = 4'd6;
            endcase
        end
    endfunction

    always @(*) begin
        n_Ball_X = r_Ball_X;
        n_Ball_Y = r_Ball_Y;
        n_VX     = r_VX;
        n_VY     = r_VY;
        n_Speed_Level = r_Speed_Level;
        n_P1     = r_P1;
        n_P2     = r_P2;
        n_Game_Over = r_Game_Over;

        // Top / bottom walls
        if (r_Ball_Y < 0) begin
            n_Ball_Y = 11'sd0;
            n_VY     = -r_VY;
        end else if (r_Ball_Y > MAX_Y) begin
            n_Ball_Y = MAX_Y;
            n_VY     = -r_VY;
        end

        // Left paddle (x = 40..47)
        if ((r_VX < 0) && (r_Ball_X < 11'sd49) && (r_Ball_X > 11'sd39)) begin
            if ((r_Ball_Y + 11'sd8 > $signed({1'b0, i_Paddle_L})) &&
                (r_Ball_Y < $signed({1'b0, i_Paddle_L}) + 11'sd80)) begin
                n_Ball_X = 11'sd48;
                n_Speed_Level = (r_Speed_Level == MAX_SPEED_LEVEL) ? MAX_SPEED_LEVEL
                                                                   : r_Speed_Level + 3'd1;
                n_VX     = {7'b0, speed_x(n_Speed_Level)};
                n_VY     = (n_VY < 0) ? -{7'b0, speed_y(n_Speed_Level)}
                                      :  {7'b0, speed_y(n_Speed_Level)};
            end
        end

        // Right paddle (x = 592..599)
        if ((r_VX > 0) && (r_Ball_X > 11'sd583) && (r_Ball_X < 11'sd600)) begin
            if ((r_Ball_Y + 11'sd8 > $signed({1'b0, i_Paddle_R})) &&
                (r_Ball_Y < $signed({1'b0, i_Paddle_R}) + 11'sd80)) begin
                n_Ball_X = 11'sd584;
                n_Speed_Level = (r_Speed_Level == MAX_SPEED_LEVEL) ? MAX_SPEED_LEVEL
                                                                   : r_Speed_Level + 3'd1;
                n_VX     = -{7'b0, speed_x(n_Speed_Level)};
                n_VY     = (n_VY < 0) ? -{7'b0, speed_y(n_Speed_Level)}
                                      :  {7'b0, speed_y(n_Speed_Level)};
            end
        end

        // Goals
        if (r_Ball_X < 0) begin
            // P2 scored: serve toward P1 (right).
            n_P2     = r_P2 + 4'd1;
            n_Ball_X = START_X;
            n_Ball_Y = START_Y;
            n_VX     = SPEED_X;
            n_VY     = (((r_P1 + r_P2) & 1) == 0) ? SPEED_Y : -SPEED_Y;
            n_Speed_Level = 3'd0;
            if (n_P2 == 4'd9)
                n_Game_Over = 1'b1;
        end else if (r_Ball_X > 11'sd640) begin
            // P1 scored: serve toward P2 (left).
            n_P1     = r_P1 + 4'd1;
            n_Ball_X = START_X;
            n_Ball_Y = START_Y;
            n_VX     = -SPEED_X;
            n_VY     = (((r_P1 + r_P2) & 1) == 0) ? SPEED_Y : -SPEED_Y;
            n_Speed_Level = 3'd0;
            if (n_P1 == 4'd9)
                n_Game_Over = 1'b1;
        end
    end

    always @(posedge i_Clk) begin
        if (i_Reset || i_Reset_Game) begin
            r_Ball_X    <= START_X;
            r_Ball_Y    <= START_Y;
            r_VX        <= SPEED_X;
            r_VY        <= -SPEED_Y;
            r_Speed_Level <= 3'd0;
            r_P1        <= 4'd0;
            r_P2        <= 4'd0;
            r_Game_Over <= 1'b0;
            r_Phase     <= 1'b0;
        end else if (!r_Game_Over) begin
            if (i_Frame_Tick) begin
                // Phase 0: advance the ball.
                r_Ball_X <= r_Ball_X + r_VX;
                r_Ball_Y <= r_Ball_Y + r_VY;
                r_Phase  <= 1'b1;
            end else if (r_Phase) begin
                // Phase 1: resolve collisions and scoring.
                r_Ball_X    <= n_Ball_X;
                r_Ball_Y    <= n_Ball_Y;
                r_VX        <= n_VX;
                r_VY        <= n_VY;
                r_Speed_Level <= n_Speed_Level;
                r_P1        <= n_P1;
                r_P2        <= n_P2;
                r_Game_Over <= n_Game_Over;
                r_Phase     <= 1'b0;
            end
        end
    end

    assign o_Ball_X = r_Ball_X[9:0];
    assign o_Ball_Y = r_Ball_Y[9:0];
    assign o_Score_P1 = r_P1;
    assign o_Score_P2 = r_P2;
    // On a win the losing digit is blanked to zero: 90 or 09.
    assign o_Score_Packed = (r_P1 == 4'd9) ? {r_P1, 4'd0} :
                            (r_P2 == 4'd9) ? {4'd0, r_P2} :
                                             {r_P1, r_P2};
    assign o_Game_Over = r_Game_Over;
endmodule
