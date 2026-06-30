# my_FIFO

After a guest lecture for the course in Formal Verification at RPTU, I set myself the goal to write my own FIFO and its properties to verify it. The description is based on the information found [here](https://www.ti.com/lit/an/scaa042a/scaa042a.pdf). The design I chose is a synchronous FIFO with concurrent Read/Write.

### About the specification

The input and output signals are the ones described in the document mentioned above. While for timing, I used as a reference the digrams shown [here](https://www.efinixinc.com/docs/fifo2-core-ug-v2.8.pdf) since they go into more detail. The main aspects I took from the document about the handling of data for my_fifo are that: Write happens immediately after the write signal is asserted. Read takes one clock cycle to be seen on the output. I didn’t implement a read valid or write acknowledgment since it wasn’t included in the document from TI, but I might in the future for verification purposes. I will implement the properties from [this paper](https://doi.org/10.48550/arXiv.1606.02347) to verify the memory.
Some properties to verify would be:

- Reset sequence.
- Read is not allowed when empty.
- Write is also not allowed when full.
- Empty and Full signals are active only when the FIFO is in such conditions.
- All the valid data written can be read.
- FIFO respects First-In-First-Out behavior.

### RTL Bugs found after first commit

1. Because there are two different clocks, the reset sequence triggers at different times. One condition would be to assert the reset signal long enough so that both clock domains can correctly assert it, but I found it more practical and maybe even safer to implement an asynchronous reset. I could have also implemented some logic to put an internal reset signal down when reset is asserted in both domains and keep it synchronous.
2. Read timing was not correct. I rearranged the state transitions and moved data assignmet to memory into sequential logic.
3. After changes done in **2.** the Empty and full signals were not raising correctly when a write was done in the last position. I had to add another transition from IDLE to FULL.
4. EMPTY and FULL can overlap. I wanted to avoid the generic, yet elegant, solution of adding an extra bit to the position indicator pointer just see how I would have approached the problem by myself. I thought I could just avoid it by controlling the state transitions carefully or adding more states but at this point I will just implement it.


### Pending

1. Verify data integrity and ordering - Implemented. Propertiy Fails.
2. Verify completeness - Currently with problems parsing reset.