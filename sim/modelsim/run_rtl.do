# ============================================================================
# ModelSim RTL simulation script (portable version of the NativeLink script)
# Usage (from this folder):  vsim -do run_rtl.do
# ============================================================================

transcript on
if {[file exists rtl_work]} {
    vdel -lib rtl_work -all
}
vlib rtl_work
vmap work rtl_work

vlog -vlog01compat -work work ../../rtl/safetymonitor.v
vlog -vlog01compat -work work ../../tb/tb_safetymonitor.v

vsim -t 1ps -voptargs="+acc" work.tb_safetymonitor

add wave -radix unsigned /tb_safetymonitor/*
view structure
view signals
run -all
wave zoom full
