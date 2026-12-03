module Binary_To_7Seg (
    input  wire [3:0] i_Binary_Num,
    output reg  [6:0] o_Seg // Active-low: {A,B,C,D,E,F,G}
);
    always @(*) begin
        case (i_Binary_Num)
            4'h0: o_Seg = 7'b0000001;
            4'h1: o_Seg = 7'b1001111;
            4'h2: o_Seg = 7'b0010010;
            4'h3: o_Seg = 7'b0000110;
            4'h4: o_Seg = 7'b1001100;
            4'h5: o_Seg = 7'b0100100;
            4'h6: o_Seg = 7'b0100000;
            4'h7: o_Seg = 7'b0001111;
            4'h8: o_Seg = 7'b0000000;
            4'h9: o_Seg = 7'b0000100;
            4'hA: o_Seg = 7'b0001000;
            4'hB: o_Seg = 7'b1100000;
            4'hC: o_Seg = 7'b0110001;
            4'hD: o_Seg = 7'b1000010;
            4'hE: o_Seg = 7'b0110000;
            4'hF: o_Seg = 7'b0111000;
        endcase
    end
endmodule
