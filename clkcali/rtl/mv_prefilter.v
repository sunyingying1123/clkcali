module mv_prefilter#(
    parameter       MV_DEPTH = 3
)(
    input           clk,
    input           rst_n,
    input [2:0]     mv_in,

    output signed [2:0]    mv_prefilter_out
);
integer i;
reg [2:0] mv_reg [0:MV_DEPTH-1]; 
wire [MV_DEPTH:0] mv_sign_comb;
reg [MV_DEPTH-1:0] mv_sign_reg;
reg [MV_DEPTH-1:0] mv_not_all0;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        for (i = 0; i < MV_DEPTH; i = i + 1) begin
            mv_reg[i] <= 'd0;
        end
    end else begin
        for (i = MV_DEPTH-1; i > 0; i = i - 1) begin
            mv_reg[i] <= mv_reg[i-1]; // 将历史输入向后移动
        end
        mv_reg[0] <= mv_in; // 将当前输入写入寄存器
    end
end

integer j;
always @(*) begin
    for (j = 0; j < MV_DEPTH; j = j + 1) begin
        mv_not_all0[j] = (|mv_reg[j]); // 判断寄存器中的符号是否全为0, 全0则mv_not_all0为0
        mv_sign_reg[j] =  mv_reg[j][2]; // 提取寄存器中每个历史符号的符号位
    end
end

assign mv_sign_comb = {mv_sign_reg, mv_in[2]}; // 将当前输入的符号位与寄存器中的历史符号组合
// 判断组合后的符号是否全为0或全为1
wire sign_all_zero = (mv_sign_comb == 'd0);
wire sign_all_one = (mv_sign_comb == {(MV_DEPTH+1){1'b1}});
// 如果全为0或全为1，则输出当前输入的mv_in，否则输出0
assign mv_prefilter_out = ((sign_all_zero || sign_all_one) && (&mv_not_all0)) ? mv_in : 3'b0;

endmodule