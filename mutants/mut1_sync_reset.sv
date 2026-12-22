// MUTANT 1: synchronous reset instead of async (spec: rst_n async active-low)
// Expected: caught by the directed mid-cycle reset
`timescale 1ns / 1ps
module counter(input logic clk, input logic rst_n,clear,load,enable,input logic [3:0] din, output logic [3:0] count);
  always_ff@(posedge clk  ) begin
    if(!rst_n)
      count <= 4'd0;   
    else if(clear)
      count <= 4'd0;     
    else if(load)
      count <= din;   
    else if(enable)
     count <= count + 4'd1;  //  wrap at count = 15 
         
  end
  
endmodule



