module CTRL_10BIT #(
    parameter DATA_10 = 1, // 0
    parameter WIDTH_DATA = 10 // 数据宽度为10位
)
(
    output [WIDTH_DATA-1:0] OUT_DATA
);
    // 十进制parameter转10位二进制
    assign OUT_DATA = DATA_10; // 输出10位二进制数据
endmodule