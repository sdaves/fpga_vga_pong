module VGA_Sync (
    input  wire       i_Clk,
    input  wire       i_Reset,
    output wire       o_HSync,
    output wire       o_VSync,
    output wire       o_Active,
    output wire [9:0] o_X,
    output wire [9:0] o_Y,
    output wire       o_Frame_Tick
);
    // 640x480 @ ~60 Hz with a 25 MHz pixel clock
    localparam H_ACTIVE = 640;
    localparam H_FP     = 16;
    localparam H_SYNC   = 96;
    localparam H_BP     = 48;
    localparam H_TOTAL  = 800;

    localparam V_ACTIVE = 480;
    localparam V_FP     = 10;
    localparam V_SYNC   = 2;
    localparam V_BP     = 33;
    localparam V_TOTAL  = 525;

    reg [9:0] r_X = 10'd0;
    reg [9:0] r_Y = 10'd0;

    always @(posedge i_Clk) begin
        if (i_Reset) begin
            r_X <= 10'd0;
            r_Y <= 10'd0;
        end else if (r_X == H_TOTAL - 1) begin
            r_X <= 10'd0;
            if (r_Y == V_TOTAL - 1)
                r_Y <= 10'd0;
            else
                r_Y <= r_Y + 10'd1;
        end else begin
            r_X <= r_X + 10'd1;
        end
    end

    // Combinational outputs keep the counters small; the design closes timing
    // at roughly 50 MHz, so the comparators are not a critical path.
    assign o_HSync = ~((r_X >= H_ACTIVE + H_FP) &&
                       (r_X <  H_ACTIVE + H_FP + H_SYNC));
    assign o_VSync = ~((r_Y >= V_ACTIVE + V_FP) &&
                       (r_Y <  V_ACTIVE + V_FP + V_SYNC));
    assign o_Active = (r_X < H_ACTIVE) && (r_Y < V_ACTIVE);
    assign o_X = r_X;
    assign o_Y = r_Y;
    assign o_Frame_Tick = (r_X == 10'd0) && (r_Y == 10'd0);
endmodule
