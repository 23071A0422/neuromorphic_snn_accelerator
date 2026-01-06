/*
 * Module: stdp_engine
 * Description: Implements Online STDP (Spike-Timing Dependent Plasticity).
 * Mechanism: Trace-based Potentiation.
 * - Maintains a "Pre-Synaptic Trace" (how recently did the input fire?).
 * - When Post-Neuron fires, add Trace value to Weight.
 */

module stdp_engine #(
    parameter WEIGHT_BITS = 8,
    parameter TRACE_BITS = 4,
    parameter DECAY_RATE = 1     // How fast memory of a spike fades
)(
    input  wire                   i_clk,
    input  wire                   i_rst_n,
    input  wire                   i_pre_spike,      // Input Spike arrived
    input  wire                   i_post_spike,     // Neuron fired
    input  wire [WEIGHT_BITS-1:0] i_current_weight, // Current weight from RAM
    output reg  [WEIGHT_BITS-1:0] o_new_weight,     // Updated weight
    output reg                    o_update_en       // Write Enable for RAM
);

    reg [TRACE_BITS-1:0] pre_trace;

    // 1. Trace Dynamics (Pre-Synaptic History)
    always @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            pre_trace <= 0;
        end else begin
            if (i_pre_spike) begin
                // Spike arrived: Set trace to max (Full memory)
                pre_trace <= {TRACE_BITS{1'b1}}; 
            end else begin
                // No spike: Decay trace over time
                if (pre_trace >= DECAY_RATE)
                    pre_trace <= pre_trace - DECAY_RATE;
                else
                    pre_trace <= 0;
            end
        end
    end

    // 2. Weight Update Logic (Correlation)
    always @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            o_new_weight <= 0;
            o_update_en <= 0;
        end else begin
            o_update_en <= 0;
            o_new_weight <= i_current_weight;

            // LEARNING RULE:
            // If Neuron Spikes (Post) AND Input was active recently (Trace > 0)
            if (i_post_spike && (pre_trace > 0)) begin
                o_update_en <= 1'b1;
                
                // Add Trace value to Weight (Potentiation)
                // Check for saturation (overflow protection)
                if ((i_current_weight + pre_trace) > {WEIGHT_BITS{1'b1}})
                    o_new_weight <= {WEIGHT_BITS{1'b1}};
                else
                    o_new_weight <= i_current_weight + pre_trace;
            end
        end
    end

endmodule