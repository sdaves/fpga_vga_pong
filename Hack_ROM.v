module Hack_ROM (
    input  wire        i_Clk,
    input  wire [10:0] i_Addr,
    output reg  [15:0] o_Data
);
    reg [15:0] r_ROM [0:2047];
    initial $readmemb("program.hack", r_ROM);

    always @(posedge i_Clk) begin
        o_Data <= r_ROM[i_Addr];
    end
endmodule
