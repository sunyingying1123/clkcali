module clkcali(
    input           clk,
    input           rst_n,
    input[15:0]     d_in,       // data7 edge7 data6 edge6 ... ...
    input[3:0]      ctrl,       // Fsel, Psel
    output[5:0]     filter_out,
    output reg[7:0] out_high,
    output reg[7:0] out_thermo,
    output[7:0]     out_thermo_reverse,
    output reg signed [2:0] mv,            // 
    output wire signed [9:0] lift,          // 
    output reg signed [15:0] inter_1,       // 
    output reg signed [15:0] inter_2,       // 
    output reg signed [5:0]  mv_mul_f,      // 
    output reg signed [8:0]  mv_mul_p,      // 
    output reg              filter_out_valid
);

reg[15:0]   d_in_delay0;
reg[1:0]    d_in_delay1;
wire[16:0]  seq;
reg[7:0]    effect;
wire[2:0]   effect_sum_1;
wire[2:0]   effect_sum_2;
reg[7:0]    lag;
wire[2:0]   lag_sum_1;  //0: lead 1: lag, the sum of lags
wire[2:0]   lag_sum_2;
reg signed[1:0] vote_1;
reg signed[1:0] vote_2;
// reg signed[2:0] mv;              // 
reg[1:0]    fsel;
reg[1:0]    psel;
// reg signed[8:0] mv_mul_p;        // 
// reg signed[5:0] mv_mul_f;        // 
// reg signed[15:0] inter_1;        // 
// reg signed[15:0] inter_2;        // 
// wire signed[9:0] lift;           // 
reg[2:0]    td_in;
 reg signed[15:0] inter_1_div;        // 
reg[5:0]    filter_out_d1;
reg[5:0]    filter_out_d2;

wire[5:0]   f_max;
wire[5:0]   f_min;
wire        f_all_diff;

assign f_max = (filter_out >= filter_out_d1) ? ((filter_out >= filter_out_d2) ? filter_out : filter_out_d2)
                                          : ((filter_out_d1 >= filter_out_d2) ? filter_out_d1 : filter_out_d2);
assign f_min = (filter_out <= filter_out_d1) ? ((filter_out <= filter_out_d2) ? filter_out : filter_out_d2)
                                          : ((filter_out_d1 <= filter_out_d2) ? filter_out_d1 : filter_out_d2);
assign f_all_diff = (filter_out != filter_out_d1) && (filter_out != filter_out_d2) && (filter_out_d1 != filter_out_d2);

//-------------------------- judge -----------------------------
always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        d_in_delay0 <= 'b0;
        d_in_delay1 <= 'b0;
    end
    else begin
        d_in_delay0 <= d_in;
        d_in_delay1 <= d_in_delay0[1:0];
    end
end

assign seq = {d_in_delay1, d_in_delay0[15:1]}; // 17 bit, {data edge data ... data edge data}

always@* begin: effect_gen
    integer i;
    for(i=0; i<8; i=i+1) begin
        effect[i] = seq[2*i+2] ^ seq[2*i];
    end
end

always@* begin: lag_gen
    integer i;
    for(i=0; i<8; i=i+1) begin
        lag[i] = (~seq[2*i+2] && seq[2*i+1] && seq[2*i]) || (seq[2*i+2] && ~seq[2*i+1] && ~seq[2*i]); //011 or 100 is lag
    end
end
//vote 1
assign effect_sum_1 = effect[3] + effect[2] + effect[1] + effect[0];
assign lag_sum_1    = lag[3] + lag[2] + lag[1] + lag[0];
always@* begin
    if({lag_sum_1, 1'b0} == {1'b0, effect_sum_1}) begin
        vote_1 = $signed(2'b00);
    end
    else if({lag_sum_1, 1'b0} > {1'b0, effect_sum_1}) begin //lag
        vote_1 = $signed(2'b11);
    end
    else begin  //lead
        vote_1 = $signed(2'b01);
    end
end

//vote 2
assign effect_sum_2 = effect[7] + effect[6] + effect[5] + effect[4];
assign lag_sum_2    = lag[7] + lag[6] + lag[5] + lag[4];
always@* begin
    if({lag_sum_2, 1'b0} == {1'b0, effect_sum_2}) begin
        vote_2 = $signed(2'b00);
    end
    else if({lag_sum_2, 1'b0} > {1'b0, effect_sum_2}) begin //lag
        vote_2 = $signed(2'b11);
    end
    else begin  //lead
        vote_2 = $signed(2'b01);
    end
end

always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        mv <= $signed(3'b0);
    end
    else begin
        mv <= vote_1 + vote_2;
    end
end
//-----------------------------------------------------------

//--------------------- filter ------------------------------
always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        fsel <= 'b0;
        psel <= 'b0;
    end
    else begin
        fsel <= ctrl[3:2];
        psel <= ctrl[1:0];
    end
end

always@* begin
    case(fsel)
        2'b00: mv_mul_f = mv;       //*1
        2'b01: mv_mul_f = mv <<< 1; //*2
        2'b10: mv_mul_f = mv <<< 2; //*4
        2'b11: mv_mul_f = mv <<< 3; //*8
    endcase
end
always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        inter_1 <= $signed(16'b0);
    end
    else begin
        inter_1 <= inter_1 + mv_mul_f;
    end
end

always@* begin
    case(psel)
        2'b00: mv_mul_p = mv <<< 3; //*8
        2'b01: mv_mul_p = mv <<< 4; //*16
        2'b10: mv_mul_p = mv <<< 5; //*32
        2'b11: mv_mul_p = mv <<< 6; //*64
    endcase
end

always @* begin
    if (inter_1 >= 0)
        inter_1_div = inter_1 >>> 7;
    else
        inter_1_div = -(( -inter_1 ) >>> 7);  // 
end

always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        inter_2 <= $signed(16'b0);
    end
    else begin
        inter_2 <= inter_2 + mv_mul_p + inter_1_div;
    end
end

assign  lift    = $signed(inter_2[15:7]) - $signed(10'b10000_00000);
assign  filter_out  = lift[5:0];

//-----------------------------------------------------------
//------------------- decode --------------------------------
always@* begin
    case(filter_out[5:3])
        'd0: out_high = 'b0001_0001;
        'd1: out_high = 'b0001_0010;
        'd2: out_high = 'b0010_0010;
        'd3: out_high = 'b0010_0100;
        'd4: out_high = 'b0100_0100;
        'd5: out_high = 'b0100_1000;
        'd6: out_high = 'b1000_1000;
        'd7: out_high = 'b1000_0001;
    endcase
end

always@* begin
    if(filter_out[3]) begin //high (group) odd
        td_in = (&filter_out[2:0]) ? filter_out[2:0] : filter_out[2:0] + 'd1;
    end
    else begin      //high (group) even
        td_in = 'd7 - filter_out[2:0];
    end
end

always@* begin      //thermo decoder
    case(td_in)
        'd0: out_thermo[6:0] = 'b000_0000;
        'd1: out_thermo[6:0] = 'b000_0001;
        'd2: out_thermo[6:0] = 'b000_0011;
        'd3: out_thermo[6:0] = 'b000_0111;
        'd4: out_thermo[6:0] = 'b000_1111;
        'd5: out_thermo[6:0] = 'b001_1111;
        'd6: out_thermo[6:0] = 'b011_1111;
        'd7: out_thermo[6:0] = 'b111_1111;
    endcase
    out_thermo[7] = &filter_out[3:0];
end

assign out_thermo_reverse = ~out_thermo;

always@(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        filter_out_d1    <= 'b0;
        filter_out_d2    <= 'b0;
        filter_out_valid <= 1'b0;
    end
    else begin
        filter_out_d1    <= filter_out;
        filter_out_d2    <= filter_out_d1;
        filter_out_valid <= ((f_max - f_min) == 6'd2) && f_all_diff;
    end
end

//-----------------------------------------------------------
endmodule