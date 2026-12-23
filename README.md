# Synchronous-and-Asynchronous-FIFO

## Table of Contents
1. [Introduction](#Introduction)
2. [Synchronous FIFO](#synchronous-fifo)
3. [Asynchronous FIFO](#asynchronous-fifo)


# Introduction

FIFO stands for "First-In, First-Out." It is a type of data structure or buffer in which the first data element added (the "first in") is the first one to be removed (the "first out"). This structure is commonly used in scenarios where order of operations is important.

## Synchronous FIFO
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
Writing and reading use two independent clocks.




