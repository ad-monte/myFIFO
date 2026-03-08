set_mode setup
read_verilog -golden  -pragma_ignore {}  -version sv2012 {/import/home/vds09/projects/fifo/fifo.sv }
elaborate -golden
set_mode mv
read_sva -version {sv2012} {/import/home/vds09/projects/fifo/verif_fifo.sva}
