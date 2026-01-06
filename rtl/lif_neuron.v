/*
 * Module: lif_neuron
 * Description: Digital Leaky Integrate-and-Fire Neuron
 * * Dynamics:
 * V(t+1) = V(t) - Leak + Synaptic_Input
 * If V(t+1) >= Threshold:
 * V(t+1) = Reset_Potential
 * Fire Spike
 */

module lif_neuron #(
    parameter WIDTH = 16,
    parameter LEAK_VALUE = 16'd5,
    parameter THRESHOLD = 16'd1000,
    parameter RESET_VAL = 16'd0
)(
    input  wire             i_clk,
    input  wire             i_rst_n,
    input  wire             i_enable,
    input  wire [WIDTH-1:0] i_synaptic_current,
    output reg              o_spike
);

    reg [WIDTH-1:0] membrane_potential;
    reg [WIDTH-1:0] next_potential;

    // Synchronous Update
    always @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            membrane_potential <= RESET_VAL;
            o_spike <= 1'b0;
        end else if (i_enable) begin
            // Apply updates calculated in combinatorial block
            membrane_potential <= next_potential;
            
            // Register spike output for one cycle
            if (membrane_potential >= THRESHOLD)
                o_spike <= 1'b1;
            else
                o_spike <= 1'b0;
        end
    end

    // Combinatorial Logic for Next State
    always @(*) begin
        // Default: Hold value
        next_potential = membrane_potential;

        if (membrane_potential >= THRESHOLD) begin
            // Refractory Reset
            next_potential = RESET_VAL;
        end else begin
            // Leak and Integrate
            // Check for underflow during leak
            if (membrane_potential < LEAK_VALUE)
                next_potential = 0;
            else
                next_potential = membrane_potential - LEAK_VALUE;

            // Integrate current (add input)
            // Prevent overflow for safety (saturation)
            if ((next_potential + i_synaptic_current) < next_potential) 
                next_potential = {WIDTH{1'b1}}; // Saturate at max
            else
                next_potential = next_potential + i_synaptic_current;
        end
    end

endmodule