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

    wire w_Sel_RAM = (i_Addr[14:10] == 5'b00000); // 0x0000 - 0x03FF
    wire w_Sel_Out = (i_Addr == 15'h4000);         // 0x4000 (Display)
    wire w_Sel_Kbd = (i_Addr == 15'h6000);         // 0x6000 (Buttons)

    always @(posedge i_Clk) begin
        if (i_Load && w_Sel_RAM)
            r_RAM[i_Addr[9:0]] <= i_Data;
        r_RAM_Out <= r_RAM[i_Addr[9:0]];

        if (i_Load && w_Sel_Out) begin
            o_SevenSeg <= i_Data[7:0];
            o_LEDs     <= i_Data[11:8];
        end
    end

    // Go Board pushbuttons are active-low; expose them as 1 = pressed.
    wire [3:0] w_Switches = ~i_Switches;

    assign o_Data = w_Sel_Kbd ? {12'b0, w_Switches} : r_RAM_Out;
endmodule
