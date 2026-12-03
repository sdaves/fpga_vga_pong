module Hack_CPU (
    input  wire        i_Clk,
    input  wire        i_Enable, // 1-cycle pulse after Block RAM read settles
    input  wire        i_Reset,
    input  wire [15:0] i_InM,
    input  wire [15:0] i_Instruction,
    output wire [15:0] o_OutM,
    output wire        o_WriteM,
    output wire [14:0] o_AddressM,
    output wire [14:0] o_PC
);
    reg [15:0] r_A = 16'b0;
    reg [15:0] r_D = 16'b0;
    reg [14:0] r_PC = 15'b0;

    wire w_IsC      = i_Instruction[15];
    wire w_LoadA    = (~w_IsC) | i_Instruction[5];
    wire w_LoadD    = w_IsC & i_Instruction[4];
    assign o_WriteM = w_IsC & i_Instruction[3] & i_Enable;

    wire [15:0] w_ALU_Y = i_Instruction[12] ? i_InM : r_A;
    wire [15:0] w_ALU_Out;
    wire        w_ZR, w_NG;

    Hack_ALU alu_inst (
        .i_X(r_D), .i_Y(w_ALU_Y),
        .i_ZX(i_Instruction[11]), .i_NX(i_Instruction[10]),
        .i_ZY(i_Instruction[9]),  .i_NY(i_Instruction[8]),
        .i_F(i_Instruction[7]),   .i_NO(i_Instruction[6]),
        .o_Out(w_ALU_Out), .o_ZR(w_ZR), .o_NG(w_NG)
    );

    assign o_OutM     = w_ALU_Out;
    assign o_AddressM = r_A[14:0];
    assign o_PC       = r_PC;

    wire w_Pos  = (~w_ZR) & (~w_NG);
    wire w_Jump = w_IsC & (
        (i_Instruction[2] & w_NG)  |
        (i_Instruction[1] & w_ZR)  |
        (i_Instruction[0] & w_Pos)
    );

    always @(posedge i_Clk) begin
        if (i_Reset) begin
            r_A  <= 16'b0;
            r_D  <= 16'b0;
            r_PC <= 15'b0;
        end else if (i_Enable) begin
            if (w_LoadA) r_A <= w_IsC ? w_ALU_Out : i_Instruction;
            if (w_LoadD) r_D <= w_ALU_Out;
            r_PC <= w_Jump ? r_A[14:0] : (r_PC + 15'd1);
        end
    end
endmodule
