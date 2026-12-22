`timescale 1ns / 1ps
//  4bit counter with asynchronous active low reset and priority  clear>load>enable
// Assumptions: rst_n async active-low; clear, load, enable active-high and sampled on posedge clk (synchronous);
// up-count only, wraps 15 -> 0; priority rst_n > clear > load > enable

module counter(input logic clk, input logic rst_n,clear,load,enable,input logic [3:0] din, output logic [3:0] count);
  always_ff@(posedge clk or negedge rst_n  ) begin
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
