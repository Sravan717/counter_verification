// MUTANT 6: Load of din==15 gives 0  spec:  Load of din==15 gives 15.
// Expected: caught by the directed mid-cycle reset

`timescale 1ns / 1ps

module counter(input logic clk, input logic rst_n,clear,load,enable,input logic [3:0] din, output logic [3:0] count);
  always_ff@(posedge clk or negedge rst_n  ) begin
    if(!rst_n)
      count <= 4'd0;   
    else if(clear)
      count <= 4'd0;     
    else if(load)
      count <= (din==15)?4'd0:din;   
    else if(enable)
     count <= count + 4'd1;  //  wrap at count = 15 
         
  end
  
endmodule


