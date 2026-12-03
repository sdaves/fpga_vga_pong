module Debounce_Buttons (
    input  wire       i_Clk,
    input  wire [3:0] i_Buttons,
    output wire [3:0] o_Buttons
);
    // Sample at ~1 kHz (25 MHz / 25,000). Requiring eight agreeing samples
    // gives roughly 8 ms of debounce while sharing one counter across all
    // four buttons.
    reg [14:0] r_Tick_Count = 15'd0;
    reg        r_Tick       = 1'b0;

    always @(posedge i_Clk) begin
        if (r_Tick_Count == 15'd24999) begin
            r_Tick_Count <= 15'd0;
            r_Tick       <= 1'b1;
        end else begin
            r_Tick_Count <= r_Tick_Count + 15'd1;
            r_Tick       <= 1'b0;
        end
    end

    // Two-stage synchronizer for the asynchronous button pins.
    reg [3:0] r_Sync0 = 4'b0000;
    reg [3:0] r_Sync1 = 4'b0000;
    always @(posedge i_Clk) begin
        r_Sync0 <= i_Buttons;
        r_Sync1 <= r_Sync0;
    end

    reg [3:0] r_State  = 4'b0000;
    reg [2:0] r_Count0 = 3'd0;
    reg [2:0] r_Count1 = 3'd0;
    reg [2:0] r_Count2 = 3'd0;
    reg [2:0] r_Count3 = 3'd0;

    always @(posedge i_Clk) begin
        if (r_Tick) begin
            if (r_Sync1[0] != r_State[0]) begin
                if (r_Count0 == 3'd7) begin
                    r_State[0] <= r_Sync1[0];
                    r_Count0   <= 3'd0;
                end else
                    r_Count0 <= r_Count0 + 3'd1;
            end else
                r_Count0 <= 3'd0;

            if (r_Sync1[1] != r_State[1]) begin
                if (r_Count1 == 3'd7) begin
                    r_State[1] <= r_Sync1[1];
                    r_Count1   <= 3'd0;
                end else
                    r_Count1 <= r_Count1 + 3'd1;
            end else
                r_Count1 <= 3'd0;

            if (r_Sync1[2] != r_State[2]) begin
                if (r_Count2 == 3'd7) begin
                    r_State[2] <= r_Sync1[2];
                    r_Count2   <= 3'd0;
                end else
                    r_Count2 <= r_Count2 + 3'd1;
            end else
                r_Count2 <= 3'd0;

            if (r_Sync1[3] != r_State[3]) begin
                if (r_Count3 == 3'd7) begin
                    r_State[3] <= r_Sync1[3];
                    r_Count3   <= 3'd0;
                end else
                    r_Count3 <= r_Count3 + 3'd1;
            end else
                r_Count3 <= 3'd0;
        end
    end

    assign o_Buttons = r_State;
endmodule
