module mv_prefilter#(
    parameter       MV_DEPTH = 3
)(
    input           clk,
    input           rst_n,
    input [2:0]     mv_in,

    output [2:0]    mv_prefilter_out
);
integer i;
reg [MV_DEPTH-1:0] mv_sign_reg;
wire [MV_DEPTH:0] mv_sign_comb;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        mv_sign_reg <= 'd0;
    end else begin
        mv_sign_reg <= {mv_sign_reg[MV_DEPTH-2:0], mv_in[2]}; // 只关注mv_in的符号位
    end
end

assign mv_sign_comb = {mv_sign_reg, mv_in[2]}; // 将当前输入的符号位与寄存器中的历史符号组合
// 判断组合后的符号是否全为0或全为1
wire all_zero = (mv_sign_comb == 'd0);
wire all_one = (mv_sign_comb == {MV_DEPTH+1{1'b1}});
// 如果全为0或全为1，则输出当前输入的mv_in，否则输出0
assign mv_prefilter_out = (all_zero || all_one) ? mv_in : 3'b0;

endmodule