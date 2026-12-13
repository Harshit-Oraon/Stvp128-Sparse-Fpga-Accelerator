## ============================================================================
## ZedBoard Constraints for Sparse Dot Product Accelerator
## Target: xc7z020clg484-1 (ZedBoard)
## ============================================================================

## ============================================================================
## PROCESSING SYSTEM CLOCK - 100 MHz from PS
## ============================================================================
## The PS generates FCLK_CLK0 internally at 100MHz with its own timing constraints.
## Additional manual clock constraints are not required.

## ============================================================================
## BITSTREAM CONFIGURATION
## ============================================================================
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.UNUSEDPIN PULLUP [current_design]

## ============================================================================
## NOTE: Since the Sparse Dot Product accelerator is connected to the PS
## via AXI (GP0), there are NO external PL pin assignments needed.
## All communication is memory-mapped through the ZYNQ PS.
## ============================================================================

