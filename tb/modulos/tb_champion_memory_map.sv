`timescale 1ns/1ps
// Testbench individual de champion_memory_map.
// Enderecos de instrucao e de dados, erros, prioridade na ROM e espera por resposta.
// ONDA: clk imem_req_valid imem_req_ready imem_resp_valid imem_resp_data dmem_req_valid dmem_req_write dmem_resp_valid dmem_resp_data dmem_resp_error ; 20 ; 160
module tb_champion_memory_map;
 integer testes=0, erros=0, i;
 reg clk=0; always #5 clk=~clk;

 reg rst=1,imem_req_valid=0,imem_resp_ready=1,dmem_req_valid=0,dmem_req_write=0,dmem_resp_ready=1;
 reg [29:0] imem_req_addr=0,dmem_req_addr=0; reg [31:0] dmem_req_wdata=0; reg [3:0] dmem_req_mask=0;
 wire imem_req_ready,imem_resp_valid,imem_resp_error,dmem_req_ready,dmem_resp_valid,dmem_resp_error;
 wire [31:0] imem_resp_data,dmem_resp_data;
 champion_memory_map dut(.clk(clk),.rst(rst),
  .imem_req_valid(imem_req_valid),.imem_req_ready(imem_req_ready),.imem_req_addr(imem_req_addr),
  .imem_resp_valid(imem_resp_valid),.imem_resp_ready(imem_resp_ready),.imem_resp_data(imem_resp_data),.imem_resp_error(imem_resp_error),
  .dmem_req_valid(dmem_req_valid),.dmem_req_ready(dmem_req_ready),.dmem_req_addr(dmem_req_addr),.dmem_req_write(dmem_req_write),
  .dmem_req_wdata(dmem_req_wdata),.dmem_req_mask(dmem_req_mask),
  .dmem_resp_valid(dmem_resp_valid),.dmem_resp_ready(dmem_resp_ready),.dmem_resp_data(dmem_resp_data),.dmem_resp_error(dmem_resp_error));
 reg [31:0] rom[0:511], ram[0:2047], d; reg [10:0] w;
 // Enderecos em bytes; a interface usa enderecos de palavra.
 task buscar(input [31:0] end_b, input erro, input [31:0] e);
  begin
   @(negedge clk); imem_req_valid=1; imem_req_addr=end_b[31:2]; #1; conferir(imem_req_ready===1);
   @(negedge clk); imem_req_valid=0;
   conferir(imem_resp_valid===1); conferir(imem_resp_error===erro); conferir(imem_resp_data===e);
  end
 endtask
 task dado(input wr, input [31:0] end_b, input [31:0] v, input erro, input [31:0] e);
  begin
   @(negedge clk); dmem_req_valid=1; dmem_req_write=wr; dmem_req_addr=end_b[31:2]; dmem_req_wdata=v; dmem_req_mask=4'hf;
   #1; conferir(dmem_req_ready===1);
   @(negedge clk); dmem_req_valid=0;
   conferir(dmem_resp_valid===1); conferir(dmem_resp_error===erro); if(!wr || erro) conferir(dmem_resp_data===e);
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
  $dumpfile("tb_champion_memory_map.vcd"); $dumpvars(0, tb_champion_memory_map);
  for(i=0;i<512;i=i+1) begin rom[i]=$random; dut.u_rom.memory[i]=rom[i]; end
  repeat(2) @(negedge clk); conferir(imem_req_ready===0); conferir(dmem_req_ready===0); rst=0;
  buscar(32'h00400000,0,rom[0]); buscar(32'h00400004,0,rom[1]);
  dado(1,32'h10010000,32'hcafe0001,0,0); dado(0,32'h10010000,0,0,32'hcafe0001);
  dado(0,32'h00400008,0,0,rom[2]);                         // dado constante lido da ROM
  dado(1,32'h00400008,32'h1,1,0);                          // a ROM nao aceita escrita
  dado(0,32'h00400008,0,0,rom[2]);
  dado(0,32'h20000000,0,1,0); buscar(32'h00000000,1,0);    // fora do mapa
  buscar(32'h004007fc,0,rom[511]); buscar(32'h00400800,1,0);
  dado(1,32'h10011ffc,32'h77,0,0); dado(0,32'h10011ffc,0,0,32'h77); dado(0,32'h10012000,0,1,0);
  // pedido simultaneo a ROM: a porta de dados tem prioridade e a busca espera
  @(negedge clk); imem_req_valid=1; imem_req_addr=30'h00100005; dmem_req_valid=1; dmem_req_write=0; dmem_req_addr=30'h00100006; #1;
  conferir(imem_req_ready===0); conferir(dmem_req_ready===1);
  @(negedge clk); dmem_req_valid=0; #1; conferir(dmem_resp_data===rom[6]); conferir(imem_req_ready===1);
  @(negedge clk); imem_req_valid=0; conferir(imem_resp_valid===1); conferir(imem_resp_data===rom[5]);
  // resposta retida enquanto o receptor nao esta pronto
  imem_resp_ready=0; imem_req_valid=1; imem_req_addr=30'h00100007;
  repeat(3) begin @(negedge clk); conferir(imem_resp_valid===1); conferir(imem_resp_data===rom[5]); conferir(imem_req_ready===0); end
  imem_resp_ready=1; @(negedge clk); imem_req_valid=0; conferir(imem_resp_data===rom[7]);
  for(i=0;i<500;i=i+1) begin w=$random; d=$random; ram[w]=d; dado(1,32'h10010000+4*w,d,0,0); dado(0,32'h10010000+4*w,0,0,d); buscar(32'h00400000+4*w[8:0],0,rom[w[8:0]]); end
  if(erros==0) $display("PASS champion_memory_map: %0d verificacoes", testes);
  else $display("FAIL champion_memory_map: %0d erros em %0d verificacoes", erros, testes);
  $finish;
 end
endmodule
