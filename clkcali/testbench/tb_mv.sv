`timescale 1ns / 1ps                                                                                     
/****************************************Copyright (c)************************************************** 
**----------------------------------------FILE Info----------------------------------------------------- 
** File name					:	tb_mv.sv                                                                 
** Last modified Date	:	2026-05-24                                                                     
** Last Version				:	1.0                                                                              
** Descriptions       :	tb_mv                                                                 
** Modified by:				                                                                                   
** Modified date:			                                                                                   
** Version:					                                                                                     
** Descriptions:		                                                                                     
**                                                                                                       
**------------------------------------------------------------------------------------------------------ 
*******************************************************************************************************/ 

module tb_mv();
`define DUMP;
string dump_file;
initial begin
    `ifdef DUMP
        if($value$plusargs("FSDB=%s",dump_file))
            $display("dump_file = %s",dump_file);
        $fsdbDumpfile(dump_file);        
        $fsdbDumpvars(0, tb_mv);
        $fsdbDumpMDA();
    `endif

end

parameter vcd_start = 19690-10;
parameter vcd_hold = 10;

// `define VCD_ON;
initial begin
    `ifdef VCD_ON
        #vcd_start;
        $dumpfile("./vcd_top.vcd");
        $dumpvars(0,tb_mv);
        #vcd_hold;
        # 100;
        $fclose("./vcd_top.vcd");
    `endif
end
logic       				clk												;
logic       				rst_n											;

logic [2:0] data_in, mv_prefilter_out;
logic out_valid;

mv_prefilter#(
    .MV_DEPTH(3)
)u_mv_prefilter(
    .clk (clk),
    .rst_n (rst_n),
    .mv_in (data_in[2:0]),
    .mv_prefilter_out (mv_prefilter_out)
);
always #5 clk = ~clk;	
initial begin
    clk     					= 1'b0;
    rst_n   					= 1'b0;
    #1000;          	
    rst_n   					= 1'b1;
    #100000;
    $finish(); 
end

initial begin
    data_in = 3'b0;
    @(posedge rst_n);

    repeat(10) begin
        // repeat(100) begin
        //     @(posedge clk);
        //     data_in <= data_in + 1;
        // end

        // repeat(100) begin
        //     @(posedge clk);
        //     data_in <= data_in;
        //     @(posedge clk);
        //     data_in <= data_in + 1;
        //     @(posedge clk);
        //     data_in <= data_in - 2;
        //     @(posedge clk);
        //     data_in <= data_in + 1;
        // end

        
        @(posedge clk);
        data_in <= 0;
        
        @(posedge clk);
        data_in <= 1;
        
        @(posedge clk);
        data_in <= 2;
        
        @(posedge clk);
        data_in <= 3;

        @(posedge clk);
        data_in <= 2;

        @(posedge clk);
        data_in <= 1;

        
        @(posedge clk);
        data_in <= -3;
        
        @(posedge clk);
        data_in <= 0;

        @(posedge clk);
        data_in <= -2;
        
        @(posedge clk);
        data_in <= -1;

        
        @(posedge clk);
        data_in <= -1;
        
        @(posedge clk);
        data_in <= -2;
        
        @(posedge clk);
        data_in <= -3;
    end
end

logic [7:0] cnt;
always_ff @(posedge clk or negedge rst_n)
if(!rst_n)begin
    cnt <= 'h0;         
end
else begin
    cnt <= cnt + 'h1; 
end


endmodule
