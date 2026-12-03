module Debounce_Switch (
    input  wire i_Clk,
    input  wire i_Switch,
    output wire o_Switch
);
    // 10 ms at 25 MHz
    localparam [17:0] DEBOUNCE_LIMIT = 18'd250000;

    reg [1:0]  r_Sync  = 2'b00;
    reg [17:0] r_Count = 18'd0;
    reg        r_State = 1'b0;

    always @(posedge i_Clk) begin
        // Synchronize the asynchronous button input.
        r_Sync <= {r_Sync[0], i_Switch};

        if (r_Sync[1] != r_State && r_Count < DEBOUNCE_LIMIT)
            r_Count <= r_Count + 18'd1;
        else if (r_Count == DEBOUNCE_LIMIT) begin
            r_State <= r_Sync[1];
            r_Count <= 18'd0;
        end else
            r_Count <= 18'd0;
    end

    assign o_Switch = r_State;
endmodule
