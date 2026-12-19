`timescale 1ns/1ps
// Testbench individual de load_unit.
// LB, LH, LW, LBU e LHU em todos os deslocamentos, com deteccao de acesso desalinhado.
// ONDA: load_type offset memory_data load_data access_is_invalid ; 0 ; 100
module tb_load_unit;
 integer testes=0, erros=0, i;
 reg [1:0] offset; reg [2:0] load_type; reg [31:0] memory_data,e,v; wire [31:0] load_data; wire access_is_invalid; reg inv; integer k;
 load_unit dut(.offset(offset),.memory_data(memory_data),.load_type(load_type),.load_data(load_data),.access_is_invalid(access_is_invalid));
 task aplicar(input [2:0] t, input [1:0] o, input [31:0] m);
  begin
   load_type=t; offset=o; memory_data=m; v=m>>(8*o); inv=0; e=0;
   case(t)
    0: e=$signed(v[7:0]); 4: e=v[7:0];
    1: begin e=$signed(v[15:0]); inv=o[0]; end
    5: begin e=v[15:0]; inv=o[0]; end
    2: begin e=m; inv=(o!=0); end
    default: inv=1;
   endcase
   #10; conferir(access_is_invalid===inv); if(!inv) conferir(load_data===e);
  end
 endtask

 task conferir(input ok);
  begin
   testes=testes+1;
   if(ok!==1'b1) begin
    erros=erros+1;
    if(erros<=10) $display("ERRO em t=%0t ns, verificacao %0d", $time, testes);
   end
  end
 endtask

 initial begin
  $dumpfile("tb_load_unit.vcd"); $dumpvars(0, tb_load_unit);
  aplicar(0,0,32'h807f01ff); aplicar(0,1,32'h807f01ff); aplicar(0,3,32'h807f01ff); aplicar(4,3,32'h807f01ff);
  aplicar(1,2,32'h807f01ff); aplicar(5,2,32'h807f01ff); aplicar(2,0,32'h807f01ff);
  aplicar(1,1,32'h807f01ff); aplicar(2,2,32'h807f01ff); aplicar(5,0,32'h807f01ff);
  for(i=0;i<200;i=i+1) for(k=0;k<32;k=k+1) aplicar(k[4:2],k[1:0],$random);
  if(erros==0) $display("PASS load_unit: %0d verificacoes", testes);
  else $display("FAIL load_unit: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
