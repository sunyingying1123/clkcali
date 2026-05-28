module window#(
    parameter       WINDOW_SIZE = 256
)(
    input           clk,
    input           rst_n,
    input [5:0]     data_in,

    output reg      out_valid
);
parameter       RANGE = 3;
reg [$clog2(WINDOW_SIZE)-1:0]   cnt_valid;
reg [$clog2(WINDOW_SIZE)-1:0]   cnt_range0, cnt_range1, cnt_range2;

wire data_oversize, data_undersize, out_of_range;

reg [5:0] range_min, range_max;
wire [5:0] range_min_next, range_max_next;



// 新data_in不在range范围
assign data_oversize = data_in > range_max;
assign data_undersize = data_in < range_min;
assign out_of_range = data_oversize || data_undersize;
assign data_in_range = ~out_of_range;

// 更新后的range范围（根据每次新输入的data_in更新range_min）
assign range_min_next = data_undersize ? data_in : (data_oversize ? (data_in - (RANGE - 1)) : range_min);
assign range_max_next = range_min_next + (RANGE - 1);

// 当新输入的data_in不在当前range范围内时，更新range_min/max
always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        range_min <= 'b0;
        range_max <= RANGE - 1;
    end else if (out_of_range) begin
        range_min <= range_min_next;
        range_max <= range_max_next;
    end
end

// 判断cnt_range0/1/2中哪些不在新range内
wire range0_out_of_range, range1_out_of_range, range2_out_of_range;
reg range0_out_dly, range1_out_dly, range2_out_dly;
assign range0_out_of_range = (range_min > range_max_next) || (range_min < range_min_next);
assign range1_out_of_range = (range_min + 'd1 > range_max_next) || (range_min + 'd1 < range_min_next);
assign range2_out_of_range = (range_min + 'd2 > range_max_next) || (range_min + 'd2 < range_min_next);
//-------------------- STAGE 2 ----------------------
// pipe for next stage
reg data_in_range_dly, data_oversize_dly, data_undersize_dly;
reg [5:0] data_in_dly;
always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        range0_out_dly <= 1'b0;
        range1_out_dly <= 1'b0;
        range2_out_dly <= 1'b0;
        data_in_range_dly <= 1'b0;
        data_oversize_dly <= 1'b0;
        data_undersize_dly <= 1'b0;
        data_in_dly <= 'b0;
    end else begin
        range0_out_dly <= range0_out_of_range;
        range1_out_dly <= range1_out_of_range;
        range2_out_dly <= range2_out_of_range;
        data_in_range_dly <= data_in_range;
        data_oversize_dly <= data_oversize;
        data_undersize_dly <= data_undersize;
        data_in_dly <= data_in;
    end
end

/* 
当新输入的data_in不在当前range范围内时，更新cnt_valid为新range内已有的连续有效数据个数（即cnt_valid - cnt_range0/1/2中不在新range内的那个）
需要判断cnt_range0/1/2中哪些不在新range内（即哪些对应的数据不在新range内），并将cnt_valid更新为新range内已有的连续有效数据个数
*/
// 组合逻辑找出cnt_range0/1/2中不在新range内的中cnt最大的那个，并将cnt_valid更新为新range内已有的连续有效数据个数
reg [$clog2(WINDOW_SIZE)-1:0] cnt_range_out_of_range;
wire [2:0] range_out_of_range;
assign range_out_of_range = {range2_out_dly, range1_out_dly, range0_out_dly};
always @(*) begin
    if (data_oversize_dly) begin
        case(range_out_of_range)
            3'b111: cnt_range_out_of_range = cnt_valid;
            3'b011: cnt_range_out_of_range = (cnt_range0 > cnt_range1) ? cnt_range0 : cnt_range1;
            3'b001: cnt_range_out_of_range = cnt_range0;
            default: cnt_range_out_of_range = 'b0;
        endcase
    end else if (data_undersize_dly) begin
        case(range_out_of_range)
            3'b111: cnt_range_out_of_range = cnt_valid;
            3'b110: cnt_range_out_of_range = (cnt_range1 > cnt_range2) ? cnt_range1 : cnt_range2;
            3'b100: cnt_range_out_of_range = cnt_range2;
            default: cnt_range_out_of_range = 'b0;
        endcase
    end else begin
        cnt_range_out_of_range = 'b0;
    end
end

// 更新cnt
always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        cnt_valid <= 'b0;
        cnt_range0 <= 'b0;
        cnt_range1 <= 'b0;
        cnt_range2 <= 'b0;
    end else if (data_in_range_dly) begin
        cnt_valid <= cnt_valid + 1'b1;
        cnt_range0 <= (data_in_dly == range_min) ? (cnt_valid + 1'b1) : cnt_range0;
        cnt_range1 <= (data_in_dly == range_min + 'd1) ? (cnt_valid + 1'b1) : cnt_range1;
        cnt_range2 <= (data_in_dly == range_min + 'd2) ? (cnt_valid + 1'b1) : cnt_range2;
    end else begin
        if (data_oversize_dly) begin
            cnt_valid <= cnt_valid - cnt_range_out_of_range + 1'b1;
            cnt_range2 <= cnt_valid - cnt_range_out_of_range + 1'b1;
            case(range_out_of_range)
                3'b111: begin cnt_range0 <= 'd0; cnt_range1 <= 'd0; end
                3'b011: begin cnt_range0 <= cnt_range2 - cnt_range_out_of_range; cnt_range1 <= 'd0; end
                3'b001: begin cnt_range0 <= cnt_range1 - cnt_range_out_of_range; cnt_range1 <= cnt_range2 - cnt_range_out_of_range; end
                default: begin cnt_range0 <= 'd0; cnt_range1 <= 'd0; end
            endcase
        end else if (data_undersize_dly) begin
            cnt_valid <= cnt_valid - cnt_range_out_of_range + 1'b1;
            cnt_range0 <= cnt_valid - cnt_range_out_of_range + 1'b1;
            case(range_out_of_range)
                3'b111: begin cnt_range1 <= 'd0; cnt_range2 <= 'd0; end
                3'b110: begin cnt_range1 <= cnt_range0 - cnt_range_out_of_range; cnt_range2 <= 'd0; end
                3'b100: begin cnt_range1 <= cnt_range0 - cnt_range_out_of_range; cnt_range2 <= cnt_range1 - cnt_range_out_of_range; end
                default: begin cnt_range1 <= 'd0; cnt_range2 <= 'd0; end
            endcase
        end
    end
end
always @(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        out_valid <= 1'b0;
    end else if (out_of_range) begin
        out_valid <= 1'b0;
    end else if (cnt_valid == (WINDOW_SIZE -2)) begin
        out_valid <= 1'b1;
    end
end
endmodule