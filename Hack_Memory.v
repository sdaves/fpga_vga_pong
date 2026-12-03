module Hack_Memory (
    input  wire        i_Clk,
    input  wire [15:0] i_Data,
    input  wire        i_Load,
    input  wire [14:0] i_Addr,
    input  wire [3:0]  i_Switches,
    output wire [15:0] o_Data,
    output reg  [7:0]  o_SevenSeg = 8'h00,
    output reg  [3:0]  o_LEDs     = 4'h0
);
    reg [15:0] r_RAM [0:1023];
    reg [15:0] r_RAM_Out;

    wire w_Sel_RAM    = (i_Addr[14:10] == 5'b00000); // 0x0000 - 0x03FF
    wire w_Sel_Out    = (i_Addr == 15'h4000);         // 0x4000 (Display)
    wire w_Sel_Kbd    = (i_Addr == 15'h6000);         // 0x6000 (live buttons)
    wire w_Sel_Events = (i_Addr == 15'h6001);         // 0x6001 (press events)

    // Debounced buttons and sticky press events. A press sets the matching
    // bit in r_Button_Events; software clears it by writing 1s to 0x6001.
    wire [3:0] w_Debounced;
    reg  [3:0] r_Debounced_Prev = 4'b0000;
    reg  [3:0] r_Button_Events  = 4'b0000;
    wire [3:0] w_Button_Pressed = w_Debounced & ~r_Debounced_Prev;
    wire [3:0] w_Event_Clear_Data =
        (i_Load && w_Sel_Events) ? i_Data[3:0] : 4'b0000;

    Debounce_Switch debounce_1 (
        .i_Clk(i_Clk), .i_Switch(i_Switches[0]), .o_Switch(w_Debounced[0])
    );
    Debounce_Switch debounce_2 (
        .i_Clk(i_Clk), .i_Switch(i_Switches[1]), .o_Switch(w_Debounced[1])
    );
    Debounce_Switch debounce_3 (
        .i_Clk(i_Clk), .i_Switch(i_Switches[2]), .o_Switch(w_Debounced[2])
    );
    Debounce_Switch debounce_4 (
        .i_Clk(i_Clk), .i_Switch(i_Switches[3]), .o_Switch(w_Debounced[3])
    );

    always @(posedge i_Clk) begin
        if (i_Load && w_Sel_RAM)
            r_RAM[i_Addr[9:0]] <= i_Data;
        r_RAM_Out <= r_RAM[i_Addr[9:0]];

        if (i_Load && w_Sel_Out) begin
            o_SevenSeg <= i_Data[7:0];
            o_LEDs     <= i_Data[11:8];
        end

        r_Debounced_Prev <= w_Debounced;
        r_Button_Events  <= (r_Button_Events | w_Button_Pressed) &
                            ~w_Event_Clear_Data;
    end

    assign o_Data = w_Sel_Kbd    ? {12'b0, i_Switches}     :
                    w_Sel_Events ? {12'b0, r_Button_Events} :
                                   r_RAM_Out;
endmodule
