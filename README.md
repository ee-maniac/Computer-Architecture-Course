# Computer Architecture & Microprocessor Lab

* **University:** Sharif University of Technology (SUT)
* **Department:** Electrical Engineering

## Overview

This repository contains Verilog/SystemVerilog hardware designs, testbenches, and FPGA synthesis/verification projects developed for the **Computer Architecture and Microprocessor Lab** at Sharif University of Technology, targeting a **Xilinx Zynq-7000 FPGA (`xc7z010clg400-1`)** running at **50 MHz**:

* **`single-cycle-mips/`** — A 32-bit Single-Cycle MIPS processor supporting 22 R-type and I-type instructions, verified via RTL simulation (`basic` and `isort` benchmarks) and extended with Memory-Mapped I/O (MMIO) peripherals on the Zynq board.
* **`ieee754-fp-adder/`** — A 32-bit IEEE-754 single-precision floating-point adder verified via RTL test vectors and a Zynq PS–PL AXI GPIO hardware-in-the-loop (HIL) testbench across 52,020,000 randomized test vectors.

---

## 1. Single-Cycle MIPS Processor (`./single-cycle-mips`)

### Supported Instruction Set (22 Instructions)
* **R-Type (`opcode = 0x00`):** `add`, `addu`, `sub`, `subu`, `and`, `or`, `xor`, `nor`, `slt`, `sltu`
* **I-Type:** `addi`, `addiu`, `slti`, `sltiu`, `andi`, `ori`, `xori`, `lui`, `lw`, `sw`, `beq`, `bne`

### Datapath & Control Architecture
* **Control Unit (`single_cycle_mips.v` / `.sv`):** Combinational `opcode`/`funct` decoder generating `RegDst`, `ALUSrc`, `MemtoReg`, `RegWrite`, `MemWrite`, `SZEn` (sign/zero extension select), `Br_beq`, `Br_bne`, `lw_flag`, and 4-bit `AluOP`.
* **ALU (`my_alu`):** Performs 32-bit addition/subtraction with two's-complement overflow detection (`v`) for signed `slt` and carry-out inspection (`!sum[32]`) for unsigned `sltu`, bitwise logic (`AND`, `OR`, `NOR`, `XOR`), and `LUI` upper-immediate shifting.
* **Storage (`building_blocks.v`):**
  * `reg_file`: 32 × 32-bit register file with `$0` hardwired to `0x00000000`, two asynchronous read ports (`RD1`, `RD2`), and a synchronous write port (`WR`, `WD`).
  * `async_mem`: 1024 × 32-bit word-addressed memory (`address[11:2]`) with asynchronous reads and positive-edge synchronous writes.

### Zynq FPGA Memory-Mapped I/O (MMIO)
In `single_cycle_mips.sv` and `wrapper_microcontroller.v`, standard `lw` and `sw` instructions communicate with board peripherals via an address decoder operating on `AluResult`:

| Byte Address | Direction | Instruction | Peripheral / Board Resource | Width & Polarity |
| :--- | :--- | :--- | :--- | :--- |
| `4076` (`0x0FEC`) | Input | `lw` | Extension board DIP switches `dip[3:0]` (`A_dip_lsb`) | 4-bit, active-high |
| `4080` (`0x0FF0`) | Input | `lw` | Extension board DIP switches `dip[7:4]` (`B_dip_msb`) | 4-bit, active-high |
| `4084` (`0x0FF4`) | Input | `lw` | Push buttons `{button_2, ~button_mb[3:0]}` (`C_button`) | 5-bit (normalized active-high) |
| `4088` (`0x0FF8`) | Output | `sw` | Main + extension board LEDs `{led_mb[4:0], led[9:0]}` (`D_led`) | 15-bit, active-high |
| `4092` (`0x0FFC`) | Output | `sw` | 4-digit 7-segment display (`dig[3:0]` active-high, segments active-low) | 12-bit (`E_7seg`) |
| All other addresses | R/W | `lw` / `sw` | On-chip Data Memory (`dmem`) | 32-bit word-addressed |

### Simulation & Hardware Programs
* **Instruction Sanity Check (`sim/tb_basic`):** Exercises arithmetic, logical, comparison, load/store, and conditional branch instructions, dumping 21 words from Data Memory (`mem_data[50..70]`) at `PC = 0x9C`.
* **Insertion Sort Benchmark (`sim/tb_isort`):** Generates 96 pseudo-random 32-bit signed integers in Data Memory (`mem_data[32..127]`), sorts them in place, checks ordering and exact match against `exp_sorted_numbers.hex`, and verifies completion within `258,350 ns` (`< 258,400 ns`).
* **On-Board 7-Segment Adder (`fpga/programs/codee2.hex`):** Initializes a 10-entry 7-segment digit lookup table (`0`–`9`) in RAM starting at byte address `2000` (`0x7D0`), reads the two 4-bit DIP switch nibbles (`4076` and `4080`), computes their sum, and multiplexes the tens and ones digits across the 7-segment display (`4092`).

### Repository Structure
| Path | Description |
| :--- | :--- |
| `single-cycle-mips/docs` | Lab manual PDF, annotated MMIO microarchitecture diagram, and Zynq porting checklist |
| `single-cycle-mips/rtl` | Baseline (`single_cycle_mips.v`), Zynq MMIO (`single_cycle_mips.sv`), and `building_blocks.v` |
| `single-cycle-mips/sim` | `tb_basic` and `tb_isort` Verilog testbenches, assembly sources, listings, and hex files |
| `single-cycle-mips/fpga` | `wrapper_microcontroller.v`, `cons.xdc` pin constraints, TA GPIO templates, and board `.hex` programs |

---

## 2. IEEE-754 Single-Precision Floating-Point Adder (`./ieee754-fp-adder`)

### Architecture & Zynq PS–PL Co-Verification
Unlike the standalone PL MMIO architecture used for the MIPS core, the 32-bit IEEE-754 floating-point adder is verified on the **Zynq-7000 SoC (`xc7z010clg400-1`)** using a **Processor System (PS) + Programmable Logic (PL) Hardware-in-the-Loop (HIL)** testbench:

* **Programmable Logic (`fp_adder_vivado.v`):** Instantiated as an RTL module reference (`fp_adder_0`) inside the Vivado IP Integrator block design (`my_des.bd`), clocked at **50 MHz** via `rst_ps7_0_50M`.
* **PS–PL AXI Interconnect (`my_des.bd`):** Connects the Zynq7 Processing System (`processing_system7_0`, ARM Cortex-A9) through `ps7_0_axi_periph` and two memory-mapped 32-bit AXI GPIO cores (`axi_gpio_0`, `axi_gpio_1`) to drive input operands (`a`, `b`) into the FPGA fabric and read back the computed 32-bit sum (`s`).
* **Bare-Metal C Verification Harness (`sdk/my_app/src/helloworld.c`):** Runs on the ARM Cortex-A9 core, generates **52,020,000** randomized single-precision floating-point operand pairs, computes golden reference sums in software, compares them against the PL hardware output, and logs progress over USB-UART (`115200` baud, 8-N-1) with **0 errors**.
* **Pre-Synthesis RTL Simulation (`sim/`):** Verifies the core adder (`fp_adder.v`) via Verilog/SystemVerilog testbenches (`fp_adder__tb.v`, `fp_adder__tb2.sv`, `fp_adder__tb3.sv`) against hexadecimal test vectors (`fp.hex`).

### Zynq Hardware Deployment Flow
1. **Open & Build in Vivado:** Open `ieee754-fp-adder/vivado/project_1.xpr` from a directory path without spaces (e.g., `C:/fpga/fp_adder/`). Created in **Vivado 2017.4**; if using a newer release, upgrade the IP status and regenerate output products for `my_des.bd` before running **Generate Bitstream**.
2. **Export to SDK:** Select **File → Export → Export Hardware...** (with **Include bitstream** checked), then select **File → Launch SDK**.
3. **Run HIL Verification:** Connect JTAG and USB-UART (Silicon Labs CP210x driver) to the Zynq board, open the SDK Terminal at **`115200` baud (8-N-1)**, and run `my_app` via **Run As → Launch on Hardware (System Debugger)**:
   ```text
   Hello World
   Number of verified test vectors 'till now: 10000000
   Number of verified test vectors 'till now: 20000000
   Number of verified test vectors 'till now: 30000000
   Number of verified test vectors 'till now: 40000000
   Number of verified test vectors 'till now: 50000000
   Done! Number of errors in 52020000 test vectors: 0
   ```

### Repository Structure
| Path | Description |
| :--- | :--- |
| `ieee754-fp-adder/docs` | Zynq implementation guide (`fp-adder_implememntation_on_ZYNQ.pdf`), lab manual (`LabFPadder.pdf`), and IEEE-754 reference slides (`4-Floating-Point.pdf`, `FloatingPointExample.pdf`) |
| `ieee754-fp-adder/rtl` | Synthesizable 32-bit IEEE-754 floating-point adder (`fp_adder.v`) and Vivado block-design wrapper (`fp_adder_vivado.v`) |
| `ieee754-fp-adder/sim` | Verilog/SystemVerilog testbenches (`fp_adder__tb.v`, `fp_adder__tb2.sv`, `fp_adder__tb3.sv`) and hexadecimal test vectors (`fp.hex`) |
| `ieee754-fp-adder/vivado` | Vivado project (`project_1.xpr`), Zynq PS–PL AXI GPIO block design (`my_des.bd`), and RTL module source (`fp_adder_vivado.v`) |
| `ieee754-fp-adder/sdk` | Xilinx SDK standalone C verification application (`my_app/src/helloworld.c`, `platform.c`, `platform.h`, `platform_config.h`, `lscript.ld`) |
