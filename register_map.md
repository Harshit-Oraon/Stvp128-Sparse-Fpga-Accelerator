# Register Maps

Both stages expose memory-mapped AXI4-Lite slave interfaces controlled by the ARM Cortex-A9 via `Xil_Out32` / `Xil_In32`.

---

## 1. Stage 1: `sparse_dot_product_axi`
- **Base Address**: `0x43C00000` (4 KB aperture)
- **Bus Interface**: 32-bit AXI4-Lite slave (`M_AXI_GP0`)

| Offset | Register | Access | Description |
| :--- | :--- | :--- | :--- |
| `0x000` – `0x0FC` | `INPUT[0..63]` | W | 64 packed operand words: bits `[7:0]` = $A_i$ (INT8), bits `[11:8]` = $W_i$ (INT4) *(mapped to `[19:16]` in packed LUTRAM write slice)* |
| `0x100` | `CONTROL` | R/W | Bit `0` = `START` |
| `0x104` | `STATUS` | R | Bit `0` = `BUSY`, Bit `1` = `DONE` |
| `0x108` | `RESULT` | R | Signed 32-bit dot-product result $Y$ |
| `0x10C` | `NONZERO_COUNT` | R | Bits `[6:0]` = non-zero activation count $C_{\text{nz}}$ |

---

## 2. Stage 2: `STVP-128`
- **Base Address**: `0x40000000`
- **Bus Interface**: 32-bit AXI4-Lite slave (`M_AXI_GP0`)
- **Firmware Mailbox**: `0x10000000` selects demo mode (`1` = core dot-product benchmark, `2` = Sobel image filter, `3` = voice keyword recognition)

| Offset | Register | Access | Description |
| :--- | :--- | :--- | :--- |
| `0x00` | `REG_CTRL` | R/W | Bit `0` = `START`; Bit `1` = `CLEAR`; Bit `2` = `MODE` (`0` = dot product, `1` = Sobel). Write `0x01` for Mode 0, `0x05` for Mode 1 |
| `0x04` | `REG_STATUS` | R | Bit `0` = `BUSY`; Bit `1` = `DONE` flag |
| `0x08` | `REG_VEC_LEN` | R/W | Number of elements to stream (default `16384`) |
| `0x0C` | `REG_RESULT` | R | Signed 32-bit accumulated result (dot-product mode) |
| `0x10` | `REG_NONZERO` | R | Number of active (non-zero) multiplications |
| `0x14` | `REG_ZEROSKIP` | R | Number of gated (zero) multiplications |
| `0x18` | `REG_CYCLES` | R | Measured PL execution cycles |
| `0x1C` | `REG_MAGIC_ID` | R | Read-only hardware ID: `0x53545650` (`"STVP"`) |
