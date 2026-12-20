# ============================================================================
# FPGA Transport Safety Monitor - convenience targets
#   make sim    -> compile + run the testbench with Icarus Verilog
#   make wave   -> open the generated waveform in GTKWave
#   make ml     -> regenerate dataset, ML report and charts
#   make clean  -> remove generated files
# ============================================================================

BUILD := build
RTL   := rtl/safetymonitor.v
TB    := tb/tb_safetymonitor.v

.PHONY: sim wave ml clean

sim:
	@mkdir -p $(BUILD)
	iverilog -g2005 -Wall -o $(BUILD)/sim.vvp $(RTL) $(TB)
	cd $(BUILD) && vvp -n sim.vvp | tee sim.log

wave: sim
	gtkwave $(BUILD)/waveform.vcd &

ml:
	cd ml/output && python ../generate_dataset.py

clean:
	rm -rf $(BUILD)
