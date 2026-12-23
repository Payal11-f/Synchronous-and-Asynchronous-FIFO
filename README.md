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





