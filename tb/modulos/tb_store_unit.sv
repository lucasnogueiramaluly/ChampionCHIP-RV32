`timescale 1ns/1ps
// Testbench individual de store_unit.
// SB, SH e SW: mascara de bytes, posicao do dado e acesso desalinhado.
// ONDA: store_type offset store_data byte_mask write_data access_is_invalid ; 0 ; 90
module tb_store_unit;
 integer testes=0, erros=0, i;
 reg [1:0] offset,store_type; reg [31:0] store_data,e; wire [3:0] byte_mask; wire [31:0] write_data; wire access_is_invalid;
 reg [3:0] m; reg inv; integer k,n;
 store_unit dut(.offset(offset),.store_type(store_type),.store_data(store_data),.byte_mask(byte_mask),
  .write_data(write_data),.access_is_invalid(access_is_invalid));
 task aplicar(input [1:0] t, input [1:0] o, input [31:0] d);
  begin
   store_type=t; offset=o; store_data=d; e=d<<(8*o); inv=0; m=0;
   case(t)
    0: m=4'b0001<<o;
    1: if(o[0]) inv=1; else m=4'b0011<<o;
    2: if(o!=0) inv=1; else m=4'b1111;
    default: inv=1;
   endcase
   #10; conferir(access_is_invalid===inv); conferir(byte_mask===m); // acesso invalido nao escreve nada
   for(n=0;n<4;n=n+1) if(m[n]) conferir(write_data[8*n +: 8]===e[8*n +: 8]);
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
  $dumpfile("tb_store_unit.vcd"); $dumpvars(0, tb_store_unit);
  for(i=0;i<4;i=i+1) aplicar(0,i[1:0],32'h12345678);
  aplicar(1,0,32'h12345678); aplicar(1,2,32'h12345678); aplicar(2,0,32'h12345678);
  aplicar(1,1,32'h12345678); aplicar(2,3,32'h12345678);
  for(i=0;i<300;i=i+1) for(k=0;k<16;k=k+1) aplicar(k[3:2],k[1:0],$random);
  if(erros==0) $display("PASS store_unit: %0d verificacoes", testes);
  else $display("FAIL store_unit: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
