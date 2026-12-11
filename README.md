# Labs 10–12 – Morse Code Decoder and Terminal

## Introduction

The purpose of these labs is to design and implement a complete Morse code decoding system using Verilog and an FPGA board. Each lab progressively builds upon the functionality of the previous implementation.

Lab 10 focuses on detecting Morse code signals, Lab 11 introduces the conversion of Morse code into ASCII characters, and Lab 12 implements UART communication to display decoded characters on a computer terminal.

Labs 10, 11, and 12 are combined into a single repository because they share the same fundamental design and Verilog modules. The final implementation incorporates the functionality introduced throughout all three labs.

## Objectives

- Design and implement a Morse code decoder using Verilog.
- Utilize timers and counters to measure input signal duration.
- Detect dots, dashes, letter gaps, and word gaps.
- Store Morse code patterns using shift registers.
- Convert Morse code patterns into ASCII characters using a lookup table.
- Utilize a FIFO buffer to store decoded characters.
- Implement UART communication between the FPGA and a computer terminal.

---

## Lab 10 – Morse Code Decoder

### Part 1 – Morse Decoder

The objective of this part is to design a Morse code decoder that identifies different Morse code signals based on the duration of a binary input.

The decoder is implemented in the `morse_decoder.v` module. A combination of timers and counters can be used to determine how long the input signal remains asserted or deasserted.

### Input and Output Signals

| Signal | Description |
|---|---|
| `clk` | System clock |
| `b` | Morse code input |
| `dot` | Indicates that a dot has been detected |
| `dash` | Indicates that a dash has been detected |
| `lg` | Indicates the end of a letter |
| `wg` | Indicates the end of a word |

### Morse Code Timing

Morse code uses different signal durations to distinguish between dots, dashes, and gaps.

One unit of time is defined as approximately 50 milliseconds.

| Morse Code Element | Time Units | Duration |
|---|---:|---:|
| Dot | 1 | 50 ms |
| Dash | 3 | 150 ms |
| Gap between symbols | 1 | 50 ms |
| Letter gap | 3 | 150 ms |
| Word gap | 7 | 350 ms |

Since Morse code is entered manually using a pushbutton, timing ranges can be used instead of requiring exact input durations. This allows the decoder to accommodate variations in the user's button presses.

### Timer Implementation

The FPGA utilizes a 100 MHz system clock. To generate a timing interval of 50 milliseconds, the required number of clock cycles is calculated as follows:

Clock frequency = 100,000,000 Hz

Timing interval = 0.05 seconds

Clock cycles = 100,000,000 × 0.05

Clock cycles = 5,000,000

For a timer that begins counting at zero, the final counter value would be 4,999,999.

The timer and counter work together to measure the duration of the Morse code input and determine which output signal should be asserted.

### Part 2 – Morse Decoder Application

The Morse code decoder is integrated with a 5-bit shift register and a 3-bit up/down/load counter.

Whenever a dot or dash is detected, the shift register stores the corresponding binary value.

| Morse Code Symbol | Binary Representation |
|---|---:|
| Dot | 0 |
| Dash | 1 |

The counter keeps track of the number of Morse code symbols entered. This is necessary because the supported Morse code characters contain between one and five symbols.

The counter's load input allows the symbol count to return to zero after reaching its specified limit.

### Example Morse Code Patterns

| Character | Morse Code | Binary Pattern | Symbol Count |
|---|---|---|---:|
| E | . | 0 | 1 |
| T | - | 1 | 1 |
| A | .- | 01 | 2 |
| N | -. | 10 | 2 |
| S | ... | 000 | 3 |
| O | --- | 111 | 3 |
| H | .... | 0000 | 4 |
| 5 | ..... | 00000 | 5 |
| 0 | ----- | 11111 | 5 |

The symbol count is important because different Morse code characters can have the same numerical binary representation when leading zeros are included.

### FPGA Implementation

| FPGA Component | Function |
|---|---|
| Pushbutton | Morse code input |
| First five seven-segment digits | Display shift register contents |
| Eighth seven-segment digit | Display symbol count |
| 100 MHz clock | System clock |

---

## Lab 11 – Morse Code to ASCII

### Objective

The objective of this lab is to extend the Morse code decoder developed in Lab 10 by converting the stored Morse code patterns into ASCII characters.

A lookup table implemented using read-only memory (ROM) is used to associate each Morse code pattern with its corresponding ASCII value.

The decoded ASCII characters are then stored in a FIFO buffer and displayed using the seven-segment display.

### System Components

The system consists of the following components:

- Morse code decoder.
- 5-bit shift register.
- 3-bit symbol counter.
- Multiplexer.
- Synchronous ROM.
- FIFO buffer.
- Seven-segment display driver.

### Morse Code Lookup Table

The lookup table uses both the stored Morse code pattern and the number of symbols entered to determine the corresponding ASCII character.

The provided `morse2ascii_lut.xlsx` file is used to determine the initial values stored in the ROM.

The lookup table is based on a binary tree representation of International Morse Code. Moving left through the tree represents a dot, while moving right represents a dash.

Using both the symbol pattern and symbol count allows the system to distinguish between characters that may otherwise have similar binary representations.

### ASCII Conversion Examples

| Character | Morse Code | ASCII Decimal | ASCII Hexadecimal |
|---|---|---:|---|
| A | .- | 65 | 41 |
| B | -... | 66 | 42 |
| C | -.-. | 67 | 43 |
| E | . | 69 | 45 |
| H | .... | 72 | 48 |
| O | --- | 79 | 4F |
| S | ... | 83 | 53 |
| T | - | 84 | 54 |
| 0 | ----- | 48 | 30 |
| 1 | .---- | 49 | 31 |
| Space | Word gap | 32 | 20 |

### ROM Implementation

The ROM address is generated using the contents of the shift register and the symbol counter.

The shift register contains five bits, while the symbol counter contains three bits. Combining these values produces an 8-bit ROM address.

| ROM Property | Value |
|---|---|
| Address width | 8 bits |
| Data width | 8 bits |
| Addressable locations | 256 |
| Stored data | ASCII character codes |

When a letter gap is detected, the corresponding Morse code pattern is converted into an ASCII character.

After a letter or word gap is detected, the shift register and symbol counter are reset to prepare the system for the next character.

### Word Gap Detection

When a word gap is detected, the system must insert a space between decoded words.

The ASCII representation of a space is hexadecimal `0x20`.

A delayed word gap signal, `wg_delayed`, is used to coordinate the insertion of a space into the FIFO buffer after the final character of a word has been processed.

### FIFO Buffer

A FIFO (First-In, First-Out) buffer is used to temporarily store the decoded ASCII characters.

The FIFO allows characters to be stored and retrieved in the same order in which they were entered.

Each time a valid Morse code character is decoded, its ASCII value is written into the FIFO. A pushbutton can be used to retrieve characters from the FIFO.

The decoded ASCII values are displayed using the seven-segment display.

---

## Lab 12 – Morse Code Terminal

### Objective

The objective of this lab is to extend the Morse code to ASCII system developed in Lab 11 by transmitting decoded characters from the FPGA board to a computer terminal.

The FIFO buffer used in Lab 11 is replaced with a UART module, allowing the decoded ASCII characters to be transmitted serially to a computer.

### UART Communication

UART stands for Universal Asynchronous Receiver/Transmitter. It is a communication protocol commonly used to transfer data between digital devices.

In this implementation, UART is used to transmit ASCII characters from the FPGA board to a computer terminal.

The UART receiver is not required because the system only transmits decoded Morse code characters.

### UART Configuration

| Parameter | Configuration |
|---|---|
| Communication protocol | UART |
| Baud rate | 9600 bps |
| Data width | 8 bits |
| Transmitter | Enabled |
| Receiver | Not used |
| `rd_uart` | Connected to logic 0 |
| `TIMER_FINAL_VALUE` | 650 |

The provided UART implementation specifies a `TIMER_FINAL_VALUE` of 650 for communication at 9600 bits per second.

### System Operation

The complete Morse code terminal is designed to operate as follows:

1. The user enters Morse code using a pushbutton on the FPGA board.
2. The Morse code decoder measures the duration of each input.
3. Dots and dashes are detected and stored in the shift register.
4. The symbol counter tracks the number of symbols entered.
5. A letter or word gap indicates that a character has been completed.
6. The ROM lookup table converts the Morse code pattern into an ASCII character.
7. The ASCII character is passed to the UART transmitter.
8. The UART module transmits the character to the computer.
9. The decoded character appears on the computer terminal.
10. When a word gap is detected, an ASCII space is transmitted.

This process repeats as the user continues entering Morse code.

### Example Terminal Output

| Morse Code Input | Expected Terminal Output |
|---|---|
| `... --- ...` | SOS |
| `.... . .-.. .-.. ---` | HELLO |
| `.-- --- .-. .-.. -..` | WORLD |
| `.... . .-.. .-.. --- / .-- --- .-. .-.. -..` | HELLO WORLD |
| `.---- ..--- ...--` | 123 |

The slash in the example represents a word gap rather than an additional Morse code character.

### FPGA Implementation

| FPGA Component | Function |
|---|---|
| Pushbutton | Morse code input |
| 100 MHz clock | System clock |
| UART transmitter | Transmits decoded ASCII characters |
| Computer terminal | Displays decoded text |

---

## Project Progression

| Lab | Main Functionality | Output |
|---|---|---|
| Lab 10 | Morse code signal detection and symbol storage | Binary Morse code pattern |
| Lab 11 | Morse code to ASCII conversion using ROM and FIFO | ASCII character values |
| Lab 12 | UART communication and terminal integration | Decoded text on a computer terminal |

Each lab builds upon the previous implementation by introducing additional components and functionality. The final system combines Morse code detection, symbol storage, memory lookup, ASCII conversion, and serial communication.

## Verilog Components

| Component | Description |
|---|---|
| Morse decoder | Detects dots, dashes, letter gaps, and word gaps |
| Timer | Measures Morse code input duration |
| Counter | Tracks elapsed time and number of symbols |
| Shift register | Stores Morse code patterns |
| Multiplexer | Selects the appropriate ROM address |
| ROM | Converts Morse code patterns into ASCII |
| FIFO | Temporarily stores decoded ASCII characters in Lab 11 |
| UART | Transmits ASCII characters to the computer in Lab 12 |
| Seven-segment driver | Displays numerical values and system information |

---

## Conclusion

Labs 10–12 demonstrate the progressive development of a complete Morse code communication system using Verilog and an FPGA board.

Lab 10 introduces the fundamental concepts of Morse code detection through timers, counters, and shift registers. Lab 11 extends the design by incorporating memory elements and lookup tables to convert Morse code patterns into ASCII characters. Lab 12 completes the system by implementing UART communication, allowing decoded messages to be displayed on a computer terminal.

Throughout these labs, several important digital design concepts are combined, including synchronous logic, timing control, shift registers, memory addressing, FIFO buffers, lookup tables, and serial communication.

The project demonstrates how individual digital components can be integrated into a larger functional communication system. Combining all three labs into a single repository reflects the progressive development of the project and allows the shared Verilog modules to be organized without unnecessary duplication.
