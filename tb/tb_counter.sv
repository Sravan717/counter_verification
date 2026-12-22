`timescale 1ns / 1ps
module tb_counter;
  localparam int CLK_PERIOD = 10;
  
  // 1. declare the signals that connect to DUT and reference variables
  logic clk =0;
  logic rst_n,clear,load,enable;
  logic [3:0] din;
  logic [3:0] count,exp_count;
  int errors;  
  int checks;
  //2.instantiate the DUT
  counter inst1(.clk(clk),.rst_n(rst_n),.clear(clear),.load(load),.enable(enable),.din(din),.count(count));
   // 3. Clock Generation & Waveform Dump
  always #(CLK_PERIOD / 2) clk = ~clk;  
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb_counter);
  end
  // 4. Reset & Initialization Task
  task init;
    begin
      rst_n =0;  // reset applied initially
      clear =0;
      load =0;
      enable =0;
      errors =0;
      din =0;
      
      end
  endtask
  
  
  // helper task to apply stimulus
  task automatic apply(input logic clr,ld,ena,input logic [3:0] d );
    @(negedge clk);
    clear<=clr;
    load <=ld;
    din  <=d;
    enable <=ena;
  endtask
    
   // 5. Directed Stimulus Task 
  task test_directed;
      rst_n =0;
    repeat (10) @(negedge clk);
    rst_n <= 1;
    
    // Hold test
    repeat (3) @(negedge clk);// all controls off
    
    // Enable / wrap-around test    
    repeat (20)begin apply(0,0,1,0);
    end
    
    // Load test  and enable
    apply(0,1,0,4'd11);
    
    repeat(20) begin apply(0,0,1,4'd11);
    end
    
    // priority checks: clear > load > enable
    apply(1,1,0,4'd10);
    apply(0,1,1,4'd15);
    apply(1,1,1,4'd12);
    apply(0,1,0,4'd9);
    repeat (3)  apply(0,0,0,4'd9);   // hold at 9
    
    //  test for asynch clear 
    #1 clear = 1; // here count is non zero
    #1 clear =0;    
    apply(1,0,0,4'd5);    // clear alone, count != 0  
    apply(0,0,1,4'd9);     
    repeat (3) @(negedge clk);             // count is nonzero again
     // Mid-cycle asynchronous reset check
    #12 rst_n = 0;
    #CLK_PERIOD rst_n = 1;
    
  // missed bins     
    apply(0,1,0,4'd15);
    apply(1,0,1,4'd15);
    apply(0,1,1,4'd15);
    apply(0,1,0,4'd10);
    
  endtask
 //6.randomized stimulus
  task test_random;
    repeat(200) begin @(negedge clk);
      //equal probability randomization
      
      clear <= $urandom_range(0, 1);
      load <= $urandom_range(0, 1);
      din  <=  $urandom_range(0, 15);
      enable <= $urandom_range(0, 1);        
    end
    // bias the probabilities
    repeat(500) begin @(negedge clk);
   clear  <= ($urandom_range(0, 99) < 5);   // ~5% probability of 1
   load   <= ($urandom_range(0, 99) < 8);   // ~8% probability of 1
  enable <= ($urandom_range(0, 99) < 80);  // ~80% probability of 1
      din    <=  ($urandom_range(0,1))?$urandom_range(11,15):$urandom_range(0,10);    
    // 50% chance for [11:15], 50% chance for [0:10]
if ($urandom_range(0,99) < 3) begin
  if ($urandom_range(0,1)) begin       // pulse fully between edges
    #1 rst_n = 0;  #($urandom_range(1,3)) rst_n = 1;   // ends at +2..+4
  end else begin                       // pulse spanning a posedge
    #2 rst_n = 0;  #($urandom_range(4,6)) rst_n = 1;   // ends at +6..+8
  end
end
    end
  endtask
  
// 7. Reference Model 
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      exp_count <= 4'd0;
    else if (clear)
      exp_count <= 4'd0;
    else if (load)
      exp_count <= din;
    else if (enable)
      exp_count <= 4'((exp_count + 1) % 16);
  end
  
   // 8A. Self-Checking Monitor

  task automatic compare;      
    checks++; //
    if ($isunknown(count) || count !== exp_count) begin
      $error("[%0t] MISMATCH: DUT count = %0d, Expected = %0d (rst_n=%b, clear=%b, load=%b, enable=%b)",
             $time, count, exp_count, rst_n, clear, load, enable);
      errors++;
    end
  endtask

  always @(posedge clk)   begin #1; compare; end   // check after every clock edge
  always @(negedge rst_n) begin #1; compare; end   // check right after an async reset
  
  //8B  coverage
  
  covergroup cg @(posedge clk iff rst_n);
  cp_ctrl : coverpoint {clear, load, enable};          // 8 auto bins: every combination
  cp_cnt  : coverpoint count { bins zero = {0};
                               bins mid  = {[1:14]};
                               bins max  = {15}; }
    cp_din  : coverpoint din iff (load && !clear) { bins zero = {0};
                                         bins mid  = {[1:14]};
                                        bins max  = {15}; }
  cp_wrap : coverpoint (count==15 && enable && !clear && !load) { bins hit = {1}; }
  x_ctrl_cnt : cross cp_ctrl, cp_cnt;   // e.g. clear alone while count != 0
endgroup
cg cg_i = new();
  int cov_rst_nz;
  always @(negedge rst_n) if (count != 0) cov_rst_nz++;
  
  
 // 9. Main Test Execution & Summary 
  initial begin
    process::self().srandom(1);    
    init;   
    test_directed;
    test_random;
    repeat (2) @(posedge clk); #2;
        if (errors == 0 && checks > 0)
      $display("TEST PASSED! checks=%0d", checks);
    else
      $display("TEST FAILED: errors=%0d checks=%0d", errors, checks);
    $display("functional coverage = %0.1f%%", cg_i.get_inst_coverage());
     $display("reset while count!=0: %0d", cov_rst_nz);
    
    $display("ctrl=%0.1f cnt=%0.1f din=%0.1f wrap=%0.1f cross=%0.1f",
  cg_i.cp_ctrl.get_inst_coverage(), cg_i.cp_cnt.get_inst_coverage(),
  cg_i.cp_din.get_inst_coverage(),  cg_i.cp_wrap.get_inst_coverage(),
  cg_i.x_ctrl_cnt.get_inst_coverage());
    $finish;
    
  end  
   // 10. Watchdog Timeout
  initial begin
    #(CLK_PERIOD * 5000);
    $fatal(1, "[%0t] SIMULATION TIMEOUT!", $time);
  end
    
endmodule



