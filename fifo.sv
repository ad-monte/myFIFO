/*
The following description is based on the information described in https://www.ti.com/lit/an/scaa042a/scaa042a.pdf 

*/

module my_fifo #(

    parameter int unsigned WIDTH = 16,
    parameter int unsigned LENGTH = 8
)(
    input logic read_clk, write_clk,
    input logic rst,
    input logic read_en,
    input logic write_en,
    input logic [(WIDTH -1):0] data_in,
    output logic [(WIDTH -1):0] data_out,
    output logic fifo_empty, fifo_full
    
);


logic [(LENGTH -1):0][(WIDTH -1):0] fifo_data;
logic [(WIDTH -1):0] new_data_out, current_data_out, w_data, new_data_in, current_data_in;

localparam int pos_width = $clog2(LENGTH);
//logic [(pos_width -1):0] new_pos_read,current_pos_read, new_pos_write, current_pos_write, fill_status;
logic [pos_width:0] new_pos_read,current_pos_read, new_pos_write, current_pos_write, current_rpos_gray, current_wpos_gray, current_rpos_sync, current_wpos_sync;


logic r_wrap, w_wrap;//next_r_wrap, next_w_wrap;

typedef enum { R_EMPTY, R_IDLE, READ_OP} r_fifostates;
typedef enum { W_FULL, W_IDLE, WRITE_OP} w_fifostates;

r_fifostates read_current_state, read_new_state;
w_fifostates write_current_state, write_new_state;

assign data_out = current_data_out;
//assign new_data_in = data_in;

//combinational assign to current pos bit 
assign r_wrap = current_pos_read[pos_width];
assign w_wrap = current_pos_write[pos_width];

assign current_rpos_gray = bin2gray(current_pos_read);
assign current_wpos_gray = bin2gray(current_pos_write);

synchronizer #(.NUM_FF(2), .RESET_VALUE('0), .DATA_WIDTH(pos_width+1)) write_sync (
    .resetn(rst),.clk(read_clk),.data_in(current_wpos_gray),.data_out(current_wpos_sync)); //clocks must be from opposite domain.

synchronizer #(.NUM_FF(2), .RESET_VALUE('0), .DATA_WIDTH(pos_width+1)) read_sync (
    .resetn(rst),.clk(write_clk),.data_in(current_rpos_gray),.data_out(current_rpos_sync)); //clodks must be from opposite domain.






function logic [(pos_width-1):0] bin2gray(input logic [(pos_width-1):0] binary);
    logic [(pos_width-1):0] gray;
    gray = binary ^ (binary>>1);
    return gray;
endfunction

/*function logic [(pos_width-1):0] gray2bin(input logic [(pos_width-1):0] gray);
    logic [(pos_width-1):0] binary;
    binary = gray;
    for (int i = pos_width-2; i >= 0; i--) begin
        binary[i] = binary[i+1] ^ gray[i];
    end
    return binary;
endfunction*/


//combinational assignment of full and empty signals

//assign fifo_full = current_pos_write == current_pos_read;           //(bin2gray(current_pos_write) == current_rpos_sync);
//assign fifo_empty = (current_pos_read == current_pos_write) && (r_wrap == w_wrap);



always_ff @( posedge read_clk or posedge rst ) begin : sequential_logic_read
    if (rst) begin
        current_pos_read <= 0;    
        read_current_state <= R_EMPTY; 
        current_data_out <= 0; //for reset output is 0. in normal empty condition data out is the last read value      
        //r_wrap<=0;
    end else begin
        current_pos_read <= new_pos_read;
        read_current_state <= read_new_state;
        current_data_out <= new_data_out;
        //r_wrap<=next_r_wrap;
                
    end    
end

always_ff @( posedge write_clk or posedge rst ) begin : sequential_logic_write
    if (rst) begin    
    current_pos_write <= '0;    
    write_current_state <= W_IDLE;
    current_data_in <= '0;///should it tho?
    //w_wrap<=0;

    end else begin    
        current_pos_write <= new_pos_write;    
        write_current_state <= write_new_state;
        fifo_data[current_pos_write[(pos_width-1):0]][(WIDTH -1):0] <= w_data;       
        //w_wrap<=next_w_wrap;
    end    
end

always_comb /*@(read_current_state, read_en, current_pos_read, current_data_out, current_pos_write, w_data, write_current_state, w_wrap, r_wrap)*/ begin : read_comb_logic

    case (read_current_state)
        R_EMPTY: begin
            //fifo_empty = 1; //this feels like the more correct one 
            //next_r_wrap = r_wrap; //all except when wrap arround

            if ((current_pos_read == current_pos_write)) begin 
                read_new_state = R_EMPTY; 
                new_pos_read = current_pos_read; 
                new_data_out = current_data_out;
                fifo_empty = 1;  
                           
                
                            
            end else if (read_en) begin
                    read_new_state = READ_OP;
                    
                    new_pos_read = current_pos_read + 1;
                    
                    new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read[(pos_width-1):0]][(WIDTH -1):0];                    
                    fifo_empty = 0;//maybe not needed

                    /*if (current_pos_read == (LENGTH-1)) begin //overflow logic
                    new_pos_read = '0;
                    next_r_wrap = ~r_wrap;
                    end else begin 
                    new_pos_read = current_pos_read + 1;                    
                    end  */ 

                    if ((new_pos_read[pos_width-1:0] == current_pos_write[pos_width-1:0]) && (new_pos_read[pos_width]==w_wrap))begin ///may not be necesary??
                    read_new_state = R_EMPTY;
                    new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read[(pos_width-1):0]][(WIDTH -1):0];
                    fifo_empty = 0;                    
                    end
                    
                end else begin
                    read_new_state = R_IDLE;
                    new_pos_read = current_pos_read;                    
                    new_data_out = current_data_out;
                    fifo_empty = 0;//maybe not needed
                                        
                end 
        end          
    
        R_IDLE: begin
            
            fifo_empty = 0;
            //next_r_wrap = r_wrap; //all except when wrap arround

            if (read_en) begin 
                read_new_state = READ_OP;
                new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read[(pos_width-1):0]][(WIDTH -1):0];  
                
                /*if (current_pos_read == (LENGTH-1)) begin //overflow logic
                    new_pos_read = '0;
                    next_r_wrap = ~r_wrap;
                    end else begin 
                    new_pos_read = current_pos_read + 1;                    
                end */ 

                new_pos_read = current_pos_read + 1; 

                if ((new_pos_read[pos_width-1:0] == current_pos_write[pos_width-1:0]) && (new_pos_read[pos_width]==w_wrap)) begin
                    read_new_state = R_EMPTY;
                    new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read[(pos_width-1):0]][(WIDTH -1):0];
                    fifo_empty = 0;
                end          

            end else begin
                read_new_state = R_IDLE;
                new_pos_read = current_pos_read;                    
                new_data_out = current_data_out;                
            end  

        end

        READ_OP: begin           
                        
            //fifo_empty = 0;
            //next_r_wrap = r_wrap; //all except when wrap arround

           /* if (current_pos_read == current_pos_write) begin
                read_new_state = R_EMPTY;
                new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read][(WIDTH -1):0];
                fifo_empty = 1;//should i?                

            end else*/ if (read_en) begin
                read_new_state = READ_OP;
                new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read[(pos_width-1):0]][(WIDTH -1):0];  
                fifo_empty = 0;
                
                /*if (current_pos_read == (LENGTH-1)) begin //overflow logic
                    new_pos_read = '0;
                    next_r_wrap = ~r_wrap;
                    end else begin 
                    new_pos_read = current_pos_read + 1;                    
                end  */ 
                new_pos_read = current_pos_read + 1; 
                if ((new_pos_read[pos_width-1:0] == current_pos_write[pos_width-1:0]) && (new_pos_read[pos_width]==w_wrap)) begin
                read_new_state = R_EMPTY;
                new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read[(pos_width-1):0]][(WIDTH -1):0];
                fifo_empty = 0;
                end



            end else begin
                read_new_state = R_IDLE;
                new_pos_read = current_pos_read;                    
                new_data_out = current_data_out;
                fifo_empty = 0;  
            end           

        end

        default: begin
            read_new_state = R_IDLE;
        end

    endcase
    
end

always_comb /*@(write_current_state, data_in, w_data, write_en, current_pos_write, current_pos_read, r_wrap, w_wrap)*/ begin : write_comb_logic

    case (write_current_state)
    W_FULL: begin
        
        //next_w_wrap = w_wrap;

        if ((current_pos_write[pos_width-1:0] == current_pos_read[pos_width-1:0]) && (w_wrap != r_wrap)) begin
            fifo_full = 1;
            write_new_state = W_FULL;
            w_data = fifo_data[current_pos_write[(pos_width-1):0]][(WIDTH -1):0];
            new_pos_write = current_pos_write;
        end else begin 
            fifo_full = 0;

            if (write_en) begin
            
            write_new_state = WRITE_OP;   
            w_data = data_in;  
            
           /* if (current_pos_write == (LENGTH-1)) begin //wrap around
            new_pos_write = '0;
            next_w_wrap = ~w_wrap;
            end else begin 
                new_pos_write = current_pos_write + 1;                
            end*/
            new_pos_write = current_pos_write + 1;


            if ((new_pos_write[pos_width-1:0] == current_pos_read[pos_width-1:0]) && (new_pos_write[pos_width] != r_wrap)) begin //doesnt feel correct bc now there are two transition conditiosn to full from itself
            
            write_new_state = W_FULL;
            w_data = data_in;
            end

            end else begin
                write_new_state = W_IDLE;
                new_pos_write = current_pos_write; 
                w_data = fifo_data[current_pos_write[(pos_width-1):0]][(WIDTH -1):0];  

            end 
        end       

    end

    W_IDLE: begin     
        
        //next_w_wrap = w_wrap;
        fifo_full = 0;
        if (write_en) begin            
            write_new_state = WRITE_OP;   
            w_data = data_in;     

            /*if (current_pos_write == (LENGTH-1)) begin //wrap around
            new_pos_write = '0;
            next_w_wrap = ~w_wrap;
            end else begin 
                new_pos_write = current_pos_write + 1;                
            end   */

            new_pos_write = current_pos_write + 1;


            if((new_pos_write[pos_width-1:0] == current_pos_read[pos_width-1:0]) && (new_pos_write[pos_width] != r_wrap))  begin //transition to full
            fifo_full = 0;
            write_new_state = W_FULL;
            w_data = data_in;
            end 

        end else begin
            write_new_state = W_IDLE;
            new_pos_write = current_pos_write; 
            w_data = fifo_data[current_pos_write[(pos_width-1):0]][(WIDTH -1):0];    
        end    

    end

    WRITE_OP: begin        
        
        //next_w_wrap = w_wrap;
        //fifo_data[current_pos_write][(WIDTH -1):0] = current_data_in;

       /* if(current_pos_write == current_pos_read) begin
            fifo_full = 1;
            write_new_state = W_FULL;
            w_data = fifo_data[current_pos_write][(WIDTH -1):0];
        end else */ 
        if (write_en) begin
            fifo_full = 0;
            write_new_state = WRITE_OP;   
            w_data = data_in;     
            
            /*if (current_pos_write == (LENGTH-1)) begin //wrap around
            new_pos_write = '0;
            next_w_wrap = ~w_wrap;
            end else begin 
                new_pos_write = current_pos_write + 1;                
            end*/

            new_pos_write = current_pos_write + 1;             

            if((new_pos_write[pos_width-1:0] == current_pos_read[pos_width-1:0]) && (new_pos_write[pos_width] != r_wrap))  begin //could do or current pos_write == current pos_read or add if outside
            fifo_full = 0; //it was 0
            write_new_state = W_FULL;
            w_data = data_in;// its empty it should not write
            //w_data = fifo_data[current_pos_write][(WIDTH -1):0]; 
            end

        end else begin
            fifo_full = 0;
            write_new_state = W_IDLE;
            new_pos_write = current_pos_write; 
            w_data = fifo_data[current_pos_write[(pos_width-1):0]][(WIDTH -1):0];  


        end
 
    end    
    default: begin
        write_new_state = W_IDLE;
    end
    endcase    
end

endmodule