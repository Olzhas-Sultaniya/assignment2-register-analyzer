# Assignment 2: Register and Memory Operations Analyzer (`x86-64 NASM`)

## A. Project Overview

This project implements **Assignment 2: Registers, Addressing Modes, Processor Flags, and Bitwise Operations** using **x86-64 NASM (Intel syntax)** targeting Windows 64-bit in the **SASM 3.16.0 IDE**.

The **Register and Memory Operations Analyzer** (`src/register_analyzer.asm`) is a standalone assembly program that exercises core processor mechanics directly on CPU registers and RAM without high-level abstractions or external I/O libraries. Every required calculation is executed with real x86-64 instructions and verified by inspecting CPU registers, `RFLAGS`, and memory locations in the debugger.

Summary of implemented functionality:
- **Register Organization:** Loads 64-bit, 16-bit, and 8-bit variables from `.data` into matching registers and demonstrates how modifying `AL`, `AX`, and `EAX` affects `RAX` (plus equivalent demonstrations for `RBX`, `RCX`, and `RDX`).
- **Addressing Modes:** Demonstrates register, immediate, direct memory, register-indirect (`LEA` + `[RBX]`), based-indexed (`[RBX + RCX*8]`), and displacement-plus-indexed addressing on a 5-element 64-bit array, storing each retrieved element in `.bss`.
- **Processor Flags:** Triggers and inspects `ZF`, `CF`, `SF`, and `OF` immediately after arithmetic instructions (`sub rax, 25`, `sub ax, 5`, `add al, 1`).
- **Bitwise Operations:** Executes 8-bit `AND`, `OR`, `XOR`, and `NOT` on `0x3C` and `0x0F` using `AL` and saves each result to `.bss`.

---

## B. Register Organization

### Declared Variables in `.data` (Part 1A, Task 1)

| Variable | Directive | Size | Initial Value | Destination Register |
| :--- | :---: | :---: | :--- | :---: |
| `value_a` | `dq` | 8 bytes (64-bit) | `100` (`0x64`) | `RAX` |
| `value_b` | `dq` | 8 bytes (64-bit) | `250` (`0xFA`) | `RBX` |
| `value_c` | `dq` | 8 bytes (64-bit) | `500` (`0x1F4`) | `RCX` |
| `byte_data` | `db` | 1 byte (8-bit) | `0x3A` (`58`) | `AL` |
| `word_data` | `dw` | 2 bytes (16-bit) | `0x1234` (`4660`) | `DX` (after `xor rdx, rdx`) |

### General-Purpose Register Sizes and Relationships

In x86-64, each legacy general-purpose register shares overlapping views of the same physical 64-bit storage:

| 64-bit | 32-bit (bits 0–31) | 16-bit (bits 0–15) | High 8-bit (bits 8–15) | Low 8-bit (bits 0–7) |
| :---: | :---: | :---: | :---: | :---: |
| `RAX` | `EAX` | `AX` | `AH` | `AL` |
| `RBX` | `EBX` | `BX` | `BH` | `BL` |
| `RCX` | `ECX` | `CX` | `CH` | `CL` |
| `RDX` | `EDX` | `DX` | `DH` | `DL` |

#### Sub-Register Modification Experiment on `RAX`

| Step | Instruction | `RAX` (64-bit) | `EAX` (32-bit) | `AX` (16-bit) | `AH` | `AL` | Effect on Upper Bits |
| :---: | :--- | :--- | :--- | :--- | :---: | :---: | :--- |
| 1–2 | `mov rax, 0x123456789ABCDEF0` | `0x123456789ABCDEF0` | `0x9ABCDEF0` | `0xDEF0` | `0xDE` | `0xF0` | Full 64-bit register loaded |
| 3–4 | `mov al, 0x55` | `0x123456789ABCDE55` | `0x9ABCDE55` | `0xDE55` | `0xDE` | `0x55` | Upper 56 bits preserved |
| 5–6 | `mov ax, 0x1122` | `0x123456789ABC1122` | `0x9ABC1122` | `0x1122` | `0x11` | `0x22` | Upper 48 bits preserved |
| 7–8 | `mov eax, 0xAABBCCDD` | `0x00000000AABBCCDD` | `0xAABBCCDD` | `0xCCDD` | `0xCC` | `0xDD` | **Upper 32 bits zeroed** |

The program also verifies the same layout on `RBX` (`mov bh, 0xAA`, `mov bl, 0xBB` updating bits 8–15 and 0–7), `RCX` (`mov cx, 0xBEEF` updating bits 0–15), and `RDX` (`mov edx, 0xCAFEBABE` zeroing the upper 32 bits of `RDX`).

**Why writing to `EAX` clears the upper 32 bits of `RAX`:** The x86-64 architecture enforces implicit zero-extension on every write to a 32-bit general-purpose register (`EAX`, `EBX`, `ECX`, `EDX`, etc.). Unlike 8-bit (`AL`) and 16-bit (`AX`) writes—which must merge into the existing register value and create false data dependencies on previous instructions—zeroing bits 32–63 breaks the dependency chain for out-of-order execution and keeps 32-bit operations fast and predictable when software does not need the upper half.

### Special-Purpose and Segment Registers (Part 1B)

| Register | Category | Role |
| :---: | :--- | :--- |
| `RIP` | Special-purpose | **Instruction Pointer:** Holds the 64-bit virtual address of the next instruction to execute. |
| `RFLAGS` | Special-purpose | **Processor Flags:** Stores status flags (`ZF`, `CF`, `SF`, `OF`, `PF`, `AF`), control flags, and system flags (`IF`, etc.). |
| `RSP` | Special-purpose | **Stack Pointer:** Points to the current top of the runtime stack (grows downward toward lower addresses). |
| `RBP` | Special-purpose | **Base Pointer:** Anchors the current function's stack frame (`push rbp; mov rbp, rsp`). |
| `CS` | Segment | **Code Segment:** Selector for the code segment (observed `0x33` in Windows x64 user mode). |
| `DS` | Segment | **Data Segment:** Legacy selector for data accesses (flat 0-based model in 64-bit mode; observed `0x0`). |
| `SS` | Segment | **Stack Segment:** Selector associated with stack operations (observed `0x2B` in Windows x64 user mode). |
| `ES` | Segment | **Extra Segment:** Legacy extra data segment selector (ignored as a base in 64-bit long mode; observed `0x0`). |

- **General-purpose vs. special-purpose:** `RAX`, `RBX`, `RCX`, `RDX` (along with `RSI`, `RDI`, and `R8`–`R15`) are general-purpose registers used for arithmetic, logic, and data/address movement. `RIP`, `RFLAGS`, `RSP`, `RBP`, and the segment selectors (`CS`, `DS`, `SS`, `ES`) govern control flow, CPU status, stack structure, and memory protection. Segment registers are not modified in 64-bit user-space code.
- **How `RIP` changes during execution:** Before executing an instruction, the CPU fetches it from the address in `RIP` and advances `RIP` by that instruction's exact byte length. In the SASM debugger screenshots below, `RIP` starts at `0x401517` (at the `nop` after `mov rax, 0x123456789ABCDEF0`) and advances by 14 bytes to `0x401525` after executing `nop` (1 byte), `mov al, 0x55` (2 bytes), `nop` (1 byte), `mov ax, 0x1122` (4 bytes), `nop` (1 byte), and `mov eax, 0xAABBCCDD` (5 bytes).

![SASM debugger paused after loading 0x123456789ABCDEF0 into RAX](docs/screenshots/02_registers_initial.png)

![SASM debugger paused after modifying AL to 0x55](docs/screenshots/03_registers_after_al.png)

![SASM debugger paused after modifying AX to 0x1122](docs/screenshots/04_registers_after_ax.png)

![SASM debugger paused after writing 0xAABBCCDD into EAX, clearing upper 32 bits of RAX](docs/screenshots/05_registers_after_eax.png)

---

## C. Addressing Modes

### Register and Immediate Addressing (Part 2A)

| Instruction | Addressing Mode | Destination Operand | Source Operand | Effect |
| :--- | :--- | :---: | :---: | :--- |
| `mov rax, rbx` | Register | `RAX` (register) | `RBX` (register) | Copies the 64-bit value from `RBX` into `RAX`. |
| `mov rcx, 100` | Immediate | `RCX` (register) | `100` (constant) | Loads literal decimal `100` (`0x64`) directly into `RCX`. |
| `mov rdx, 0x1234` | Immediate | `RDX` (register) | `0x1234` (constant) | Loads literal hex `0x1234` (`4660`) directly into `RDX`. |

**Register vs. immediate operands:** A *register operand* names a CPU storage location whose current value is read or overwritten at runtime. An *immediate operand* is a fixed constant encoded directly inside the instruction bytes in `.text`; it can only be a source operand and cannot be modified at runtime.

### Memory Addressing on `numbers dq 10, 20, 30, 40, 50` (Part 2B)

Because each element is a 64-bit quadword (`dq`), every element occupies **8 bytes**. In x86-64, complex memory operands follow the effective address formula:

$$\text{EA} = \text{Base} + (\text{Index} \times \text{Scale}) + \text{Displacement}$$

- **Base:** Register holding the starting address of the array (`RBX = 0x40302B`).
- **Index:** Register holding an element offset (`RCX`).
- **Scale:** Constant multiplier matching the element width (`1`, `2`, `4`, or `8` bytes). Here `Scale = 8` because each `dq` element is 8 bytes wide.
- **Displacement:** Constant byte offset added to the computed address (e.g., `+ 8` or `+ 16`).

| Task | Mode | Instruction | Effective Address Calculation | Target Element | `.bss` Variable (Addr) | Stored Value |
| :---: | :--- | :--- | :--- | :---: | :--- | ---: |
| 1 | Direct | `mov rax, qword [numbers]` | RIP-relative label `0x40302B` | `numbers[0]` | `direct_val` (`0x407030`) | `10` |
| 2 | Register Indirect | `lea rbx, [numbers]`<br>`mov rax, qword [rbx]` | `EA = RBX = 0x40302B` | `numbers[0]` | `indirect_val` (`0x407038`) | `10` |
| 3 | Based-Indexed | `mov rcx, 2`<br>`mov rax, qword [rbx + rcx*8]` | `0x40302B + 2*8 = 0x40303B` | `numbers[2]` | `indexed_val` (`0x407040`) | `30` |
| 4a | Displacement | `mov rax, qword [rbx + 8]` | `0x40302B + 8 = 0x403033` | `numbers[1]` | `elem_second` (`0x407048`) | `20` |
| 4b | Displacement + Indexed | `mov rcx, 1`<br>`mov rax, qword [rbx + rcx*8 + 8]` | `0x40302B + 1*8 + 8 = 0x40303B` | `numbers[2]` | `elem_third` (`0x407050`) | `30` |
| 4c | Displacement + Indexed | `mov rcx, 2`<br>`mov rax, qword [rbx + rcx*8 + 16]` | `0x40302B + 2*8 + 16 = 0x40304B` | `numbers[4]` | `elem_fifth` (`0x407058`) | `50` |

*Note on `LEA`:* `lea rbx, [numbers]` computes the address of `numbers` and stores that address (`0x40302B`) into `RBX` without dereferencing memory.

![SASM debugger verification of Part 2B memory addressing and stored .bss variables](docs/screenshots/06_addressing_memory.png)

---

## D. Processor Flags (`RFLAGS`)

The four arithmetic status flags inspected immediately after each operation (before any subsequent flag-modifying instruction runs):

- **`ZF` (Zero Flag, bit 6):** Set to `1` when the result of an operation is exactly zero.
- **`CF` (Carry Flag, bit 0):** Set to `1` on an unsigned carry out of the MSB (addition) or borrow into the MSB (subtraction).
- **`SF` (Sign Flag, bit 7):** Always mirrors the most significant bit (MSB) of the result (`1` if negative in two's complement, `0` otherwise).
- **`OF` (Overflow Flag, bit 11):** Set to `1` when a signed two's complement result falls outside the representable range for that operand width.

### Flag Analysis Table (Part 3E)

| Operation | Result | `ZF` | `CF` | `SF` | `OF` | Observed `RFLAGS` |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| `25 - 25` (64-bit `RAX`) | `0` (`0x0`) | `1` | `0` | `0` | `0` | `0x246` `[ PF ZF IF ]` |
| `3 - 5` (16-bit `AX`) | `0xFFFE` (`65534` / `-2`) | `0` | `1` | `1` | `0` | `0x293` `[ CF AF SF IF ]` |
| `127 + 1` (8-bit `AL`) | `0x80` (`128` / `-128`) | `0` | `0` | `1` | `1` | `0xA92` `[ AF SF IF OF ]` |

### Explanation of Observed Flag Combinations

1. **`sub rax, 25` (`25 - 25 = 0`):** The result is `0`, so **`ZF = 1`**. There is no borrow (`CF = 0`), bit 63 is `0` (`SF = 0`), and signed arithmetic is valid (`OF = 0`).
2. **`sub ax, 5` (`3 - 5 = 0xFFFE`):**
   - **Unsigned view (`CF = 1`):** Subtracting `5` from the smaller unsigned value `3` requires borrowing `2^16` (`65536`), producing `65536 + 3 - 5 = 65534` (`0xFFFE`) and setting **`CF = 1`**.
   - **Sign bit (`SF = 1`):** Bit 15 (the MSB of 16-bit `AX`) is `1` (`0xFFFE = 1111 1111 1111 1110b`), so **`SF = 1`** regardless of whether the programmer treats the value as unsigned `65534` or signed `-2`.
   - **Signed view (`OF = 0`):** `(+3) - (+5) = -2`, which fits comfortably inside 16-bit signed range `[-32768, +32767]`, so there is no signed overflow.
3. **`add al, 1` (`127 + 1 = 0x80`):**
   - `+127` (`0x7F = 0111 1111b`) is the maximum positive signed 8-bit integer (`[-128, +127]`). Adding `1` flips the bit pattern to `1000 0000b` (`0x80`), which decodes as **`-128`** in two's complement.
   - Because two positive numbers produced a negative signed result, **`OF = 1`** and **`SF = 1`**.
   - **Signed overflow (`OF`) vs. unsigned carry (`CF`):** In unsigned 8-bit arithmetic, `127 + 1 = 128` fits easily inside `[0, 255]`, so there is no carry out of bit 7 (**`CF = 0`**). `CF` tracks unsigned out-of-range results, whereas `OF` tracks signed two's complement wrap-around across the sign boundary.

![SASM debugger verification of Zero Flag after sub rax, 25](docs/screenshots/07_flags_zf.png)

![SASM debugger verification of Carry Flag and Sign Flag after sub ax, 5](docs/screenshots/08_flags_cf_sf.png)

![SASM debugger verification of Overflow Flag and Sign Flag after add al, 1](docs/screenshots/09_flags_of.png)

---

## E. Bitwise Operations

Using 8-bit operands declared in `.data`:
- `bit_a db 0x3C` = **`0011 1100`** (`60` decimal)
- `bit_b db 0x0F` = **`0000 1111`** (`15` decimal)

### Bitwise Operations Analysis Table (Part 4E)

| Operation | Operand A (Hex / Binary) | Operand B (Hex / Binary) | Result (Hex / Binary) | `.bss` Variable |
| :---: | :---: | :---: | :---: | :--- |
| `AND` | `0x3C` (`0011 1100`) | `0x0F` (`0000 1111`) | `0x0C` (`0000 1100`) | `and_result` |
| `OR` | `0x3C` (`0011 1100`) | `0x0F` (`0000 1111`) | `0x3F` (`0011 1111`) | `or_result` |
| `XOR` | `0x3C` (`0011 1100`) | `0x0F` (`0000 1111`) | `0x33` (`0011 0011`) | `xor_result` |
| `NOT` | `0x3C` (`0011 1100`) | — | `0xC3` (`1100 0011`) | `not_result` |

- **`AND` (`0x3C & 0x0F = 0x0C`):** Compares bit positions and outputs `1` only where **both** operands have `1`. Bits **2 and 3** (`0000 1100`) remain set; all other bits are masked to `0`.
- **`OR` (`0x3C | 0x0F = 0x3F`):** Outputs `1` wherever **at least one** operand has `1`. Bits **0 through 5** (`0011 1111`) are set.
- **`XOR` (`0x3C ^ 0x0F = 0x33`):** Outputs `1` only where the corresponding bits **differ**. Bits **0, 1, 4, and 5** (`0011 0011`) differ between `0x3C` and `0x0F` and become `1`; matching bits (2, 3, 6, 7) become `0`.
- **`NOT` (`~0x3C = 0xC3`):** Unary one's complement that flips every bit independently (`0` ↔ `1`). Using 8-bit `AL` keeps the result clearly bounded to one byte (`1100 0011`).
- **Why `NOT` does not modify `RFLAGS`:** By x86 architecture specification, `NOT` is purely a bit-inversion instruction (unlike `AND`, `OR`, and `XOR`, which clear `CF`/`OF` and update `SF`, `ZF`, `PF`). Leaving `RFLAGS` untouched lets programs invert a register or bitmask between arithmetic/comparison instructions and conditional jumps without overwriting previously computed flags. This is visible in the screenshot below: `eflags` remains `0x206 [ PF IF ]` from the preceding `xor al, byte [bit_b]`.

![SASM debugger verification of bitwise AND result in AL/RAX (0x0C)](docs/screenshots/10_bitwise_and.png)

![SASM debugger verification of bitwise OR result in AL/RAX (0x3F)](docs/screenshots/11_bitwise_or.png)

![SASM debugger verification of bitwise XOR result in AL/RAX (0x33)](docs/screenshots/12_bitwise_xor.png)

![SASM debugger verification of bitwise NOT result in AL/RAX (0xC3), unchanged eflags, and .bss results](docs/screenshots/13_bitwise_not.png)

---

## F. Instructions to Compile and Run

### Environment Configuration
- **IDE:** SASM 3.16.0 (`Settings → Build → Mode: x64`)
- **Assembler:** NASM (`-f win64`, bundled with SASM)
- **Linker & Debugger:** MinGW-w64 GCC (`-m64`) and GNU GDB (bundled with SASM)
- **Source File:** `src/register_analyzer.asm`

### Running in SASM
1. Open SASM and confirm **x64** mode and **NASM** assembler are selected under **Settings → Build**.
2. Open `src/register_analyzer.asm` via **File → Open**.
3. Click **Build and Run** (`F9`) to assemble, link, and execute the program. SASM reports successful completion with exit time (~`0.021 s`).
4. To inspect registers, flags, and memory:
   - Press `F5` to start debugging in SASM (with **Debug → Show Registers** enabled) and observe `RAX`–`R15`, `RIP`, `RSP`, `RFLAGS`, and segment selectors (`CS`, `SS`, `DS`, `ES`).
   - Optionally inspect all breakpoints directly using SASM's bundled GDB:
     ```text
     nasm -f win64 -g src/register_analyzer.asm -o register_analyzer.obj
     gcc -m64 -g register_analyzer.obj -o register_analyzer.exe
     gdb register_analyzer.exe
     ```

![SASM build and run verification screenshot](docs/screenshots/01_sasm_build_run.png)

---

## G. Reflection

Working through this assignment made the internal layout of x86-64 registers much more concrete. Seeing `AL` and `AX` modify only the lower bytes of `RAX` while a 32-bit write to `EAX` immediately zeroes bits 32–63 clarified why 64-bit assembly treats 32-bit destinations differently from 8-bit and 16-bit ones. Stepping through memory accesses on the `numbers` array also showed how clean and systematic hardware effective-address calculation (`Base + Index * Scale + Displacement`) is once element size (`8` bytes for `dq`) is accounted for, and why `LEA` is essential for separating address computation from memory dereferencing.

Inspecting `RFLAGS` right after each arithmetic instruction highlighted how the processor stays agnostic to signedness: the same bit pattern (`0xFFFE` or `0x80`) simply sets `CF`, `SF`, and `OF` independently so the caller can interpret it as signed or unsigned. Implementing `AND`, `OR`, `XOR`, and `NOT` reinforced how bitwise instructions underpin practical tasks like bitmasking, permission flags, toggling states, and hardware register control. One challenge during verification was that SASM 3.16's built-in debugger initially terminated early past line 91 because its NASM listing parser scans for the keyword `segment` without stripping `;` comments—rewording the comment mentioning segment registers resolved the issue completely and allowed every register, flag, and bitwise experiment to be stepped and verified directly inside the SASM GUI.
