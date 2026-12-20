// ============================================================================
// FPGA-Based Transport Safety Monitoring System - TESTBENCH
// ============================================================================
// Description: Comprehensive testbench simulating three driving scenarios
// Scenarios:
//   1. Safe Driving - moderate acceleration, normal steering, braking
//   2. Unsafe Acceleration - high acceleration without braking
//   3. Unsafe Steering - sharp steering change (30+ units)
// ============================================================================

`timescale 1ns/1ps

module tb_safetymonitor;
    
    // ========================================================================
    // TESTBENCH SIGNALS
    // ========================================================================
    
    // Clock and reset
    reg clk;
    reg reset;
    
    // Stimulus signals
    reg [7:0] accel;
    reg [7:0] steer;
    reg brake;
    
    // Output signals to monitor
    wire danger_flag;
    wire emergency_flag;
    
    // Test control signals
    integer scenario;
    integer cycle_count;
    
    // ========================================================================
    // INSTANTIATE DESIGN UNDER TEST (DUT)
    // ========================================================================
    
    safetymonitor uut (
        .clk(clk),
        .reset(reset),
        .accel(accel),
        .steer(steer),
        .brake(brake),
        .danger_flag(danger_flag),
        .emergency_flag(emergency_flag)
    );
    
    // ========================================================================
    // CLOCK GENERATION (100 MHz -> 10 ns period)
    // ========================================================================
    
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;  // Toggle every 5 ns = 10 ns period
    end
    
    // ========================================================================
    // MONITORING & LOGGING
    // ========================================================================
    
    initial begin
        // VCD (Value Change Dump) file for waveform analysis
        $dumpfile("waveform.vcd");
        $dumpvars(0, tb_safetymonitor);
    end
    
    // Monitor output changes with detailed formatting
    initial begin
        $monitor("%0t | Accel:%3d | Steer:%3d | Brake:%b | Danger:%b | Emergency:%b", 
                 $time, accel, steer, brake, danger_flag, emergency_flag);
    end
    
    // ========================================================================
    // MAIN SIMULATION TEST VECTORS
    // ========================================================================
    
    initial begin
        // Initialize signals
        scenario = 0;
        cycle_count = 0;
        accel = 8'd0;
        steer = 8'd50;
        brake = 1'b0;
        reset = 1'b1;
        
        // Wait for clock edge to clear reset
        @(posedge clk);
        reset = 1'b0;
        @(posedge clk);
        
        // ====================================================================
        // SCENARIO 1: SAFE DRIVING (Safe)
        // ====================================================================
        scenario = 1;
        
        $display("\n");
        $display("╔════════════════════════════════════════════════════════════╗");
        $display("║ SCENARIO 1: SAFE DRIVING                                  ║");
        $display("║ Characteristics:                                           ║");
        $display("║   - Acceleration: 100-120 (moderate)                      ║");
        $display("║   - Steering: 45-55 (small changes, < 5 units)            ║");
        $display("║   - Brake: Always engaged (1)                             ║");
        $display("║ Expected Result: Both flags remain LOW                    ║");
        $display("╚════════════════════════════════════════════════════════════╝");
        $display("\n");
        
        // 20 cycles of safe driving
        repeat(20) begin
            @(posedge clk);
            accel = 8'd100 + $random % 21;  // 100-120 range
            steer = 8'd50 + ($random % 11) - 5;  // 45-55 range (small variation)
            brake = 1'b1;  // Always braking
            cycle_count = cycle_count + 1;
        end
        
        $display("✓ Scenario 1 Complete - Expected: danger_flag=0, emergency_flag=0");
        $display("  Actual: danger_flag=%b, emergency_flag=%b\n", danger_flag, emergency_flag);
        
        // Wait 20 ns between scenarios
        repeat(2) @(posedge clk);
        
        // ====================================================================
        // SCENARIO 2: UNSAFE ACCELERATION (High Accel + No Brake)
        // ====================================================================
        scenario = 2;
        
        $display("\n");
        $display("╔════════════════════════════════════════════════════════════╗");
        $display("║ SCENARIO 2: UNSAFE ACCELERATION                          ║");
        $display("║ Characteristics:                                           ║");
        $display("║   - Acceleration: 210-230 (VERY HIGH)                    ║");
        $display("║   - Steering: 50 (steady)                                 ║");
        $display("║   - Brake: Disengaged (0) - NO BRAKING!                  ║");
        $display("║ Expected Result: danger_flag pulses, emergency after 5 cy ║");
        $display("╚════════════════════════════════════════════════════════════╝");
        $display("\n");
        
        // 15 cycles of unsafe acceleration
        repeat(15) begin
            @(posedge clk);
            accel = 8'd210 + $random % 21;  // 210-230 range (THRESHOLD violation!)
            steer = 8'd50;  // Steady steering
            brake = 1'b0;  // NO BRAKING - Critical condition
            cycle_count = cycle_count + 1;
            
            // Print danger progression
            if (danger_flag || emergency_flag) begin
                $display("  [Cycle %0d] DANGER DETECTED! danger_flag=%b, emergency_flag=%b", 
                         cycle_count, danger_flag, emergency_flag);
            end
        end
        
        $display("✓ Scenario 2 Complete");
        $display("  Final State: danger_flag=%b, emergency_flag=%b\n", danger_flag, emergency_flag);
        
        // Wait 20 ns between scenarios
        repeat(2) @(posedge clk);
        
        // ====================================================================
        // SCENARIO 3: UNSAFE STEERING (Sharp Turn)
        // ====================================================================
        scenario = 3;
        
        $display("\n");
        $display("╔════════════════════════════════════════════════════════════╗");
        $display("║ SCENARIO 3: UNSAFE STEERING (Sharp Turn)                  ║");
        $display("║ Characteristics:                                           ║");
        $display("║   - Acceleration: 100 (moderate)                          ║");
        $display("║   - Steering: 20 → 80 (60 unit change, EXCEEDS 30!)      ║");
        $display("║   - Brake: Engaged (1)                                    ║");
        $display("║ Expected Result: danger_flag pulses when steering changes ║");
        $display("╚════════════════════════════════════════════════════════════╝");
        $display("\n");
        
        // Gradual steering change (simulating sharp turn)
        repeat(15) begin
            @(posedge clk);
            accel = 8'd100;  // Moderate acceleration
            // Steering ramps from 20 to 80 (large change = danger)
            steer = 8'd20 + (cycle_count % 15) * 4;  // ~4 units per cycle
            brake = 1'b1;  // Braking
            cycle_count = cycle_count + 1;
            
            if (danger_flag || emergency_flag) begin
                $display("  [Cycle %0d] STEERING DANGER! steer=%0d, danger_flag=%b", 
                         cycle_count, steer, danger_flag);
            end
        end
        
        $display("✓ Scenario 3 Complete");
        $display("  Final State: danger_flag=%b, emergency_flag=%b\n", danger_flag, emergency_flag);
        
        // ====================================================================
        // SIMULATION COMPLETE
        // ====================================================================
        
        repeat(10) @(posedge clk);  // Wait 10 more cycles
        
        $display("\n");
        $display("╔════════════════════════════════════════════════════════════╗");
        $display("║ ✓ SIMULATION COMPLETE                                     ║");
        $display("║ All scenarios executed successfully                       ║");
        $display("║ Total simulation cycles: %0d                              ║", cycle_count);
        $display("║ Next: Analyze waveforms in ModelSim viewer                ║");
        $display("╚════════════════════════════════════════════════════════════╝\n");
        
        $finish;  // End simulation
    end
    
endmodule

// ============================================================================
// TESTBENCH END
// ============================================================================
