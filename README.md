# my_FIFO

This is an ongoing project estimated to be finished by April 15th.

After a guest lecture for the course in Formal Verification at RPTU, I set myself the goal to write my own FIFO and its properties to formally verify it. The description is based on the information found [here](https://www.ti.com/lit/an/scaa042a/scaa042a.pdf). The design I chose is a synchronous FIFO with concurrent Read/Write.

### About the specification

The input and output signals are the ones described in the document mentioned above. While for timing, I used as a reference the digrams shown [here](https://www.efinixinc.com/docs/fifo2-core-ug-v2.8.pdf) since they go into more detail. The main aspects I took from the document about the handling of data for my_fifo are that: Write happens immediately after the write signal is asserted. Read takes one clock cycle to be seen on the output. I didn’t implement a read valid or write acknowledgment since it wasn’t included in the document from TI, but I might for verification purposes.
Some properties to verify would be:

- Reset sequence.
- Read is not allowed when empty.
- Write is also not allowed when full.
- Empty and Full signals are active only when the FIFO is in such conditions.
- All the valid data written can be read.
- FIFO respects First-In-First-Out behavior.

### RTL Bugs found after first commit

1. Because there are two different clocks, the reset sequence triggers at different times. One condition would be to assert the reset signal long enough so that both clock domains can correctly assert it, but I found it more practical and maybe even safer to implement an asynchronous reset.

### Pending

1. Verify data integrity and ordering - To implement.
2. Verify completeness - Currently with problems parsing reset.