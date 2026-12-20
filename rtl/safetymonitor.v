// ============================================================================
// FPGA-Based Transport Safety Monitoring System - Main Module
// ============================================================================
// Description: Monitors vehicle sensors and detects unsafe driving patterns
// Team  : Prathit Patel, Vansh Vaghela, Krish Bhavsar
// Event : NIT Jamshedpur "VLSI FOR ALL" Hackathon (AI/ML-Powered FPGA Design)
// Date  : December 2025
// ============================================================================

`timescale 1ns/1ps

module safetymonitor (
    input clk,                      // System clock (100 MHz)
    input reset,                    // Synchronous reset (active high)
    input [7:0] accel,             // Acceleration value (0-255)
    input [7:0] steer,             // Steering angle (0-255)
    input brake,                    // Brake status (1=braking, 0=not braking)
    output reg danger_flag,        // Danger condition detected
    output reg emergency_flag      // Emergency condition (sustained danger)
);

    // ========================================================================
    // INTERNAL REGISTERS & WIRES
    // ========================================================================
    
    reg [7:0] steer_prev;          // Previous steering value for delta calculation
    reg [7:0] steer_diff;          // Steering change (absolute value)
    reg [3:0] danger_count;        // Counter for sustained danger condition
    reg [1:0] state, next_state;   // FSM state registers
    
    wire danger_condition;         // Combinational danger detection
    
    // ========================================================================
    // PARAMETERS (From ML Analysis)
    // ========================================================================
    
    localparam ACCEL_HIGH = 8'd200;         // Acceleration threshold
    localparam STEER_DIFF_HIGH = 8'd30;     // Steering change threshold
    localparam DANGER_THRESHOLD = 4'd5;     // Cycles to trigger emergency
    
    // FSM State Definitions
    localparam SAFE_STATE = 2'b00;
    localparam DANGER_STATE = 2'b01;
    localparam EMERGENCY_STATE = 2'b10;
    
    // ========================================================================
    // COMBINATIONAL LOGIC
    // ========================================================================
    
    // Calculate absolute steering difference
    always @(*) begin
        if (steer >= steer_prev)
            steer_diff = steer - steer_prev;
        else
            steer_diff = steer_prev - steer;
    end
    
    // Danger condition detection (OR of all danger rules)
    assign danger_condition = ((accel >= ACCEL_HIGH) && (brake == 1'b0)) ||
                              (steer_diff >= STEER_DIFF_HIGH);
    
    // ========================================================================
    // SEQUENTIAL LOGIC - MAIN FSM & DANGER TRACKING
    // ========================================================================
    
    always @(posedge clk) begin
        if (reset) begin
            // Reset all registers to initial state
            steer_prev <= 8'd0;
            danger_count <= 4'd0;
            danger_flag <= 1'b0;
            emergency_flag <= 1'b0;
            state <= SAFE_STATE;
        end else begin
            // Store previous steering angle for next cycle
            steer_prev <= steer;
            
            // Update danger flag based on current conditions
            danger_flag <= danger_condition;
            
            // Manage danger counter and emergency flag
            if (danger_condition) begin
                // Danger condition is present
                if (danger_count < DANGER_THRESHOLD) begin
                    danger_count <= danger_count + 1'b1;
                end
                // Assert emergency flag if sustained danger reached
                emergency_flag <= (danger_count >= DANGER_THRESHOLD);
            end else begin
                // No danger condition - reset counter
                danger_count <= 4'd0;
                emergency_flag <= 1'b0;
            end
        end
    end
    
endmodule

// ============================================================================
// MODULE END
// ============================================================================
