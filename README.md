# Synchronous-and-Asynchronous-FIFO

## Table of Contents
1. [Introduction](#Introduction)
2. [Synchronous FIFO](#synchronous-fifo)
3. [Asynchronous FIFO](#asynchronous-fifo)


# Introduction

FIFO stands for "First-In, First-Out." It is a type of data structure or buffer in which the first data element added (the "first in") is the first one to be removed (the "first out"). This structure is commonly used in scenarios where order of operations is important.

## Synchronous FIFO

- Synchronous FIFO is a FIFO buffer where both read and write operations are
  controlled by the **same clock**. It stores data temporarily and gives it out
  in the order it came in (First In, First Out).

```mermaid
flowchart LR
    A[System A] -- write data --> F[Synchronous FIFO] -- read data --> B[System B]
    C([Common clock]) --> A
    C --> F
    C --> B
```

- Synchronous FIFOs are used where two parts of a system share one clock but
  are not always ready at the same time. Common use cases include:
  - **Data buffering:** holding a burst of data until the receiver can take it.
  - **Pipelines:** keeping data between stages when one stage pauses.
  - **Rate matching:** connecting a block that sends data in bursts to one that
    processes it steadily.
  - **Peripheral interfaces:** queuing bytes inside a UART or SPI controller
    when both sides use the same clock.


    <img width="388" height="166" alt="image" src="https://github.com/user-attachments/assets/449aff98-6f24-44e0-8f03-3852105f92f8" />


## Asynchronous FIFO
- Async FIFO, or Asynchronous FIFO, is a FIFO buffer where the read and write operations are controlled by independent clock domains. This means that the writing process and the reading process are driven by different clocks, which are not synchronized. Async FIFOs are used to safely transfer data between these asynchronous clock domains.

 ```mermaid
flowchart LR
    A[System A] -- write data --> F[Asynchronous FIFO] -- read data --> B[System B]
    CA([Clock A]) --> A
    CA --> F
    CB([Clock B]) --> B
    CB --> F
```


- Async FIFOs are used in various applications where data needs to be transferred between two parts of a system that operate on different clock frequencies. Some common use cases include:

- Interfacing between different clock domains: For example, transferring data between a high-speed processing unit and a slower peripheral.
- Communication between different modules: In a system-on-chip (SoC) where different modules might operate at different clock rates.
- Buffering data: To handle variations in data flow rates between producer and consumer components in digital systems.
- Bridging clock domains: In FPGA designs and other digital circuits where subsystems run at different clock speeds


### Design 
<img width="910" height="518" alt="WhatsApp Image 2026-12-23 at 12 20 57" src="https://github.com/user-attachments/assets/218c6b88-ff5d-41e9-bad6-71a8c433df9d" />

#### Asynchronous FIFO Architecture

The writer works on `wclk` and the reader on `rclk`. These clocks are
independent. The design has four parts.

- **FIFO memory:** stores the data. `data_in` is written at the location given
  by the write pointer, and `data_out` is read from the location given by the
  read pointer.

- **Write pointer handler (`wclk`):** increases the write pointer when `w_en`
  is high and the FIFO is not full. It produces the binary pointer `b_wptr` to
  address the memory and the Gray pointer `g_wptr` to send to the read side.
  It also generates `full`.

- **Read pointer handler (`rclk`):** increases the read pointer when `r_en` is
  high and the FIFO is not empty. It produces `b_rptr` and `g_rptr`, and
  generates `empty`.

- **Synchronizers:** two flip-flops in series carry each Gray pointer into the
  other clock domain, reducing the risk of metastability.

### Flow
1. Data is written and the write pointer advances.
2. `g_wptr` passes through two flip-flops clocked by `rclk`, becoming
   `g_wptr_sync`.
3. The read side compares it with `g_rptr`. If they are equal, the FIFO is
   **empty**. Otherwise data can be read.
4. After a read, `g_rptr` passes through two flip-flops clocked by `wclk`,
   becoming `g_rptr_sync`.
5. The write side compares it with `g_wptr`. If only the top two bits differ,
   the FIFO is **full**.

### Full, empty and wrapping condition
- The conditions for the FIFO to be full or empty are as follows:

--> **Empty Condition:** The FIFO is empty when the read and write pointers are both equal. This condition happens when both pointers are reset to zero during a reset operation, or when the read pointer catches up to the write pointer, having read the last word from the FIFO.

--> **Full Condition:** The FIFO is full when the write pointer has wrapped around and caught up to the read pointer. This means that the write pointer has incremented past the final FIFO address and has wrapped around to the beginning of the FIFO memory buffer.

- To distinguish between the full and empty conditions when the pointers are equal, an extra bit is added to each pointer. This extra bit helps in identifying whether the pointers have wrapped around:

--> **Wrapping Around Condition :**  When the write pointer increments past the final FIFO address, it will increment the unused Most Significant Bit (MSB) while setting the rest of the bits back to zero. The same is done with the read pointer. If the MSBs of the two pointers are different, it means that the write pointer has wrapped one more time than the read pointer. If the MSBs of the two pointers are the same, it means that both pointers have wrapped the same number of times.
This design technique helps in accurately determining the full and empty conditions of the FIFO.

#### Gray code counter
Gray code counters are used in FIFO design because they only allow one bit to change for each clock transition. This characteristic eliminates the problem associated with trying to synchronize multiple changing signals on the same clock edge, which is crucial for reliable operation in asynchronous systems.

## References
- [VLSI Verify](https://www.vlsiverify.com)







