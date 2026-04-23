module vdigital(D);
	output [9:0] D;
	electrical [9:0] D;
	
	parameter integer value = 0 from [0:1023];
	parameter real vh = 1;
	parameter real vl = 0;
	integer D0;
	integer D1;
	integer D2;
	integer D3;
	integer D4;
	integer D5;
	integer D6;
	integer D7;
	integer D8;
	integer D9;


analog begin
	@(initial_step)
	begin
		D0 = value % 2;
		D1 = value / 2 % 2;
		D2 = value / 4 % 2;
		D3 = value / 8 % 2;
		D4 = value / 16 % 2;
		D5 = value / 32 % 2;
		D6 = value / 64 % 2;
		D7 = value / 128 % 2;
		D8 = value / 256 % 2;
		D9 = value / 512 % 2;
	end
	
	V(D[0]) <+ D0 ? vh : vl;
	V(D[1]) <+ D1 ? vh : vl;
	V(D[2]) <+ D2 ? vh : vl;
	V(D[3]) <+ D3 ? vh : vl;
	V(D[4]) <+ D4 ? vh : vl;
	V(D[5]) <+ D5 ? vh : vl;
	V(D[6]) <+ D6 ? vh : vl;
	V(D[7]) <+ D7 ? vh : vl;
	V(D[8]) <+ D8 ? vh : vl;
	V(D[9]) <+ D9 ? vh : vl;
end

endmodule
