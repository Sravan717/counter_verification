// MUTANT 1: count Saturate at 15 instead of wrapping (spec: after 15 it will wrap to 0)
// Expected: caught by the directed mid-cycle reset

`timescale 1ns / 1ps

module counter(input logic clk, input logic rst_n,clear,load,enable,input logic [3:0] din, output logic [3:0] count);
  always_ff@(posedge clk or negedge rst_n  ) begin
    if(!rst_n)
      count <= 4'd0;   
    else if(clear)
      count <= 4'd0;     
    else if(load)
      count <= din;   
    else if(enable)
      count <= (count==4'd15)?count:count + 4'd1;  //  wrap at count = 15 
         
  end
  
endmodule
