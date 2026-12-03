module Hack_ALU (
    input  wire [15:0] i_X,
    input  wire [15:0] i_Y,
    input  wire        i_ZX, i_NX, i_ZY, i_NY, i_F, i_NO,
    output wire [15:0] o_Out,
    output wire        o_ZR,
    output wire        o_NG
);
    wire [15:0] w_X1 = i_ZX ? 16'b0 : i_X;
    wire [15:0] w_X2 = i_NX ? ~w_X1 : w_X1;
    wire [15:0] w_Y1 = i_ZY ? 16'b0 : i_Y;
    wire [15:0] w_Y2 = i_NY ? ~w_Y1 : w_Y1;
    wire [15:0] w_F  = i_F  ? (w_X2 + w_Y2) : (w_X2 & w_Y2);

    assign o_Out = i_NO ? ~w_F : w_F;
    assign o_ZR  = (o_Out == 16'b0);
    assign o_NG  = o_Out[15];
endmodule
