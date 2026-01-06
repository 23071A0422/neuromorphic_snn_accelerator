/*
 * Module: synapse_array
 * Description: Storage for synaptic weights.
 * * Function:
 * - Reads weight when an input spike arrives (i_pre_spike).
 * - Updates weight when STDP engine requests it (i_update_en).
 * - Organization: [128 Neurons x 256 Inputs] (Partial implementation for testchip)
 * * NOTE: For this testchip, we simulate a smaller Logical subset
 * mapping multiple inputs to single physical RAM blocks for efficiency.
 */

module synapse_array #(
    parameter NUM_NEURONS = 128,
    parameter NUM_INPUTS = 16, // Simplified for RTL demo scaling
    parameter WEIGHT_BITS = 8
)(
    input  wire                   i_clk,
    input  wire                   i_we,          // Write Enable (from STDP)
    input  wire [$clog2(NUM_INPUTS)-1:0]  i_addr_in, // Input ID (Presynaptic)
    input  wire [$clog2(NUM_NEURONS)-1:0] i_addr_n,  // Neuron ID (Postsynaptic)
    input  wire [WEIGHT_BITS-1:0] i_w_data,      // New Weight
    output reg  [WEIGHT_BITS-1:0] o_w_data       // Read Weight
);

    // Infer Block RAM
    // Size: 128 Neurons * 16 Inputs = 2048 Bytes
    // In a full chip, this would be 128 * 784 (MNIST) = 100KB
    reg [WEIGHT_BITS-1:0] memory [0:(NUM_NEURONS*NUM_INPUTS)-1];

    wire [($clog2(NUM_NEURONS)+$clog2(NUM_INPUTS))-1:0] flat_addr;
    
    // Address Flattening: Addr = NeuronID * Inputs + InputID
    assign flat_addr = (i_addr_n * NUM_INPUTS) + i_addr_in;

    always @(posedge i_clk) begin
        if (i_we) begin
            memory[flat_addr] <= i_w_data;
        end
        o_w_data <= memory[flat_addr];
    end
    
    // Initialization for simulation (Random weights)
    integer i;
    initial begin
        for (i = 0; i < NUM_NEURONS*NUM_INPUTS; i = i + 1) begin
            memory[i] = 8'd50; // Initial moderate weight
        end
    end

endmodule