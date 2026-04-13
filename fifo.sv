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
logic [(WIDTH -1):0] new_data_out, current_data_out, new_data_in, current_data_in;

localparam int pos_width = $clog2(LENGTH);
logic [(pos_width -1):0] new_pos_read,current_pos_read, new_pos_write, current_pos_write;

typedef enum { R_EMPTY, R_IDLE, READ_OP} r_fifostates;
typedef enum { W_FULL, W_IDLE, WRITE_OP} w_fifostates;

r_fifostates read_current_state, read_new_state;
w_fifostates write_current_state, write_new_state;

assign data_out = current_data_out;
assign new_data_in = data_in;



always_ff @( posedge read_clk or posedge rst ) begin : sequential_logic_read
    if (rst) begin
        current_pos_read <= 0;    
        read_current_state <= R_EMPTY;        
        
    end else begin
        current_pos_read <= new_pos_read;
        read_current_state <= read_new_state;
        current_data_out <= new_data_out;
        
    end    
end

always_ff @( posedge write_clk or posedge rst ) begin : sequential_logic_write
    if (rst) begin    
    current_pos_write <= '0;    
    write_current_state <= W_IDLE;
    current_data_in <= '0;///should it tho?

    end else begin    
        current_pos_write <= new_pos_write;    
        write_current_state <= write_new_state;
        current_data_in <= new_data_in;    
    end    
end

always @(read_current_state, read_en, current_pos_read, current_data_out, current_pos_write, current_data_in, write_current_state) begin : read_comb_logic

    case (read_current_state)
        R_EMPTY: begin


            new_pos_read = current_pos_read;                    
            
           /* if (read_en) begin 
                    
                    if (current_pos_read == current_pos_write) begin
                        new_data_out = current_data_out;
                        fifo_empty = 1;
                        read_new_state = R_EMPTY;  
                    end else begin
                        new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read][(WIDTH -1):0];
                        fifo_empty = 0;
                        read_new_state = READ_OP;
                    end                
                end else begin
                    new_data_out = current_data_out;
                    if (current_pos_read == current_pos_write) begin
                        fifo_empty = 1;
                        read_new_state = R_EMPTY;  
                    end else begin
                        fifo_empty = 0;
                        read_new_state = R_IDLE;
                    end 

            end*/
            if (current_pos_read == current_pos_write) begin 
                new_data_out = current_data_out;
                fifo_empty = 1;
                read_new_state = R_EMPTY; 
                            
            end else if (read_en) begin
                    new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read][(WIDTH -1):0];
                    fifo_empty = 0;//maybe not needed
                    read_new_state = READ_OP;
                end else begin
                    fifo_empty = 0;//maybe not needed
                    new_data_out = current_data_out;
                    read_new_state = R_IDLE;                    
                end 

            end


           
    
        R_IDLE: begin

            new_data_out = current_data_out;
            fifo_empty = 0;
            if (read_en) begin 
                read_new_state = READ_OP;
            end else begin
                read_new_state = R_IDLE;
            end  

        end
        READ_OP: begin

            
            new_data_out [(WIDTH -1):0] = fifo_data[current_pos_read][(WIDTH -1):0];
            
            fifo_empty = 0;
            if (current_pos_read == (LENGTH-1)) begin 
                new_pos_read = '0;
            end else begin 
                new_pos_read = current_pos_read + 1;
            end
            
            if (read_en) begin
                if (new_pos_read == current_pos_write) begin
                read_new_state = R_EMPTY;
                end else begin
                read_new_state = READ_OP;
                end
            end else begin
                read_new_state = R_IDLE;
            end  

        end

        default: begin
            read_new_state = R_IDLE;

        end
    endcase
    
end

always @(write_current_state, data_in, current_data_in, write_en, current_pos_write, current_pos_read) begin : write_comb_logic

    case (write_current_state)
    W_FULL: begin
        
        fifo_data[current_pos_write][(WIDTH -1):0] = fifo_data[current_pos_write][(WIDTH -1):0];
        new_pos_write = current_pos_write;
        
        if(current_pos_write == current_pos_read) begin
            fifo_full = 1;
            write_new_state = W_FULL;
        end else begin 
            fifo_full = 0;
             if (write_en) begin
            write_new_state = WRITE_OP;
            end else begin
                write_new_state = W_IDLE;
            end 
        end        

    end

    W_IDLE: begin   
        
        fifo_data[current_pos_write][(WIDTH -1):0] = fifo_data[current_pos_write][(WIDTH -1):0];       
        new_pos_write = current_pos_write;      
        fifo_full = 0;
        if (write_en) begin            
            write_new_state = WRITE_OP;           
        end else begin
            write_new_state = W_IDLE;
        end        

    end

    WRITE_OP: begin        
        fifo_data[current_pos_write][(WIDTH -1):0] = current_data_in;
        
        if (current_pos_write == (LENGTH-1)) begin 
            new_pos_write = '0;
        end else begin 
            new_pos_write = current_pos_write + 1;
        end

        if (write_en) begin
            if(new_pos_write == current_pos_read) begin
                write_new_state = W_FULL;        
                end else begin
                write_new_state = WRITE_OP;                
            end
        end else begin
            write_new_state = W_IDLE;
        end 
    end    
    default: begin
        write_new_state = W_IDLE;
    end
    endcase    
end

endmodule