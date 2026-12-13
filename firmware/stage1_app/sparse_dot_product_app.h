/**
 * ============================================================================
 * sparse_dot_product_app.h
 * ============================================================================
 * Hardware register definitions for the Sparse Dot Product AXI Accelerator.
 *
 * Register Map (base address assigned by Vivado, typically 0x43C00000):
 *
 *   Offset  | Name          | Description
 *   --------|---------------|------------------------------------------------
 *   0x000   | VEC[0]        | {20'b0, weight[3:0], activation[7:0]}
 *   0x004   | VEC[1]        | ...
 *   ...     | ...           | ...
 *   0x0FC   | VEC[63]       | Last vector entry
 *   0x100   | CONTROL       | bit[0] = START (write 1 to start computation)
 *   0x104   | STATUS        | bit[0] = BUSY, bit[1] = DONE
 *   0x108   | RESULT        | 32-bit signed dot product result
 *   0x10C   | NONZERO_COUNT | bits[6:0] = number of nonzero activations
 *
 * ============================================================================
 */

#ifndef SPARSE_DOT_PRODUCT_APP_H
#define SPARSE_DOT_PRODUCT_APP_H

#include "xil_types.h"
#include "xil_io.h"

/* ===== Register Offsets ===== */
#define SDP_VEC_BASE_OFFSET       0x000   /* Vector entries 0-63 */
#define SDP_CONTROL_OFFSET        0x100   /* Control register    */
#define SDP_STATUS_OFFSET         0x104   /* Status register     */
#define SDP_RESULT_OFFSET         0x108   /* Result register     */
#define SDP_NONZERO_COUNT_OFFSET  0x10C   /* Nonzero count       */

/* ===== Status Bits ===== */
#define SDP_STATUS_BUSY           (1 << 0)
#define SDP_STATUS_DONE           (1 << 1)

/* ===== Control Bits ===== */
#define SDP_CONTROL_START         (1 << 0)

/* ===== Helper Macros ===== */
#define SDP_WRITE_REG(base, offset, data) \
    Xil_Out32((base) + (offset), (u32)(data))

#define SDP_READ_REG(base, offset) \
    Xil_In32((base) + (offset))

/**
 * Pack an activation (int8) and weight (int4) into one 32-bit register value.
 *
 * Layout: bits[7:0]  = activation (signed 8-bit)
 *         bits[11:8] = weight     (signed 4-bit)
 *         bits[31:12] = 0
 */
static inline u32 sdp_pack_vector_entry(s8 activation, s8 weight)
{
    u32 act_field = (u32)(activation & 0xFF);
    u32 wt_field  = (u32)(weight & 0x0F) << 8;
    return act_field | wt_field;
}

/**
 * Write a single vector entry (activation + weight) at the given index.
 */
static inline void sdp_write_vector(u32 base_addr, int index,
                                     s8 activation, s8 weight)
{
    u32 data = sdp_pack_vector_entry(activation, weight);
    SDP_WRITE_REG(base_addr, SDP_VEC_BASE_OFFSET + (index * 4), data);
}

/**
 * Start the dot product computation.
 */
static inline void sdp_start(u32 base_addr)
{
    SDP_WRITE_REG(base_addr, SDP_CONTROL_OFFSET, SDP_CONTROL_START);
}

/**
 * Poll until the accelerator is done.
 */
static inline void sdp_wait_done(u32 base_addr)
{
    u32 status;
    do {
        status = SDP_READ_REG(base_addr, SDP_STATUS_OFFSET);
    } while (!(status & SDP_STATUS_DONE));
}

/**
 * Read the 32-bit signed result.
 */
static inline s32 sdp_read_result(u32 base_addr)
{
    return (s32)SDP_READ_REG(base_addr, SDP_RESULT_OFFSET);
}

/**
 * Read the nonzero activation count.
 */
static inline u32 sdp_read_nonzero_count(u32 base_addr)
{
    return SDP_READ_REG(base_addr, SDP_NONZERO_COUNT_OFFSET) & 0x7F;
}

#endif /* SPARSE_DOT_PRODUCT_APP_H */

