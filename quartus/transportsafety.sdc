# ============================================================================
# Timing constraints - FPGA Transport Safety Monitor
# ============================================================================
# The original compile (reports in ./reports) ran without an SDC file, so the
# Timing Analyzer fell back to its default 1 GHz clock and reported negative
# slack. This file constrains clk to the intended 100 MHz system clock.
# ============================================================================

create_clock -name clk -period 10.000 [get_ports {clk}]
derive_clock_uncertainty
