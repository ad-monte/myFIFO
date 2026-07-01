`timescale 1ns/1ns

module fifo_tb;

// Clock period definitions    
    parameter time clk_period1 = 10;
    parameter time clk_period2 = 16;

    logic read_clk = 0;
    logic write_clk = 0;
    logic rst;
    logic read_en;
    logic write_en;
    logic [15:0] data_in;
    logic [15:0] data_out;
    logic fifo_empty, fifo_full;

    my_fifo # (.WIDTH(16), .LENGTH(8)
    ) dut(
        .read_clk(read_clk),
        .write_clk(write_clk),
        .resetn(rst),
        .read_en(read_en),
        .write_en(write_en),
        .data_in(data_in),
        .data_out(data_out),
        .fifo_empty(fifo_empty),
        .fifo_full(fifo_full)      
    );

    always #(clk_period1/2) read_clk = ~read_clk;
    always #(clk_period2/2) write_clk = ~write_clk;

    initial begin 
    
    rst = 0;
    data_in = 16'h0001;
    read_en = 0;
    write_en = 0;
    #25;
    rst = 1;
    #15;
    //................Write buffer with 3 values
    write_en = 1;
    #10;
    data_in = 16'h0002;
    #10;
    data_in = 16'h0005;
    #15;
    data_in = 16'h0009;
    #20;
    //................Read first 2 values and generate Full signal
    read_en = 1;
    data_in = 16'h0004;
    #20;
    read_en = 0;
    data_in = 16'h0006;
    #120;
    write_en = 0;
    //...............Generate EMPTY signal
    read_en = 1; 
    #100;
    //...............Retry reset and write
    rst = 0;
    data_in = 16'h0001;
    read_en = 0;
    write_en = 0;
    #25;
    rst = 1;    
    #15;
    //................Write buffer with 3 values
    read_en = 1;
    #20;


    $finish;
    end

endmodule