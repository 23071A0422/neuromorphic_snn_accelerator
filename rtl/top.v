/*
 * Module: top
 * Description: Neuromorphic SNN Accelerator Top Level
 * Integration:
 * - 128x LIF Neurons (Parallel)
 * - 1x Shared Synapse Memory (Time-Multiplexed)
 * - 1x Event Router (Scheduler)
 * - 128x STDP Engines (Distributed Learning)
 */

module top #(
    parameter NUM_NEURONS = 128,
    parameter NUM_INPUTS = 16,
    parameter WEIGHT_BITS = 8
)(
    input  wire        i_clk,
    input  wire        i_rst_n,
    
    // External Spike Interface (Input Events)
    input  wire        i_input_valid,
    input  wire [$clog2(NUM_INPUTS)-1:0] i_input_id,
    output wire        o_busy, // Chip is processing an event
    
    // Output Spike Interface (Neuron Firing)
    output wire [NUM_NEURONS-1:0] o_neuron_spikes
);

    // Internal Signals
    wire [$clog2(NUM_NEURONS)-1:0] router_n_addr;
    wire [$clog2(NUM_NEURONS)-1:0] router_n_sel;
    wire        router_we;
    wire        router_busy;
    
    wire [WEIGHT_BITS-1:0] w_data_read;
    wire [WEIGHT_BITS-1:0] w_data_write; // From STDP
    wire        mem_we; // From STDP
    
    // Assign Busy Output
    assign o_busy = router_busy;

    // ---------------------------------------------------------
    // 1. Event Router (The Scheduler)
    // ---------------------------------------------------------
    event_router #(
        .NUM_NEURONS(NUM_NEURONS),
        .NUM_INPUTS(NUM_INPUTS)
    ) u_router (
        .i_clk(i_clk),
        .i_rst_n(i_rst_n),
        .i_input_valid(i_input_valid),
        .i_input_id(i_input_id),
        .o_router_busy(router_busy),
        .o_mem_n_addr(router_n_addr), // Address to Memory
        .o_neuron_sel(router_n_sel),  // Which neuron gets the current?
        .o_neuron_we(router_we)       // Enable injection
    );

    // ---------------------------------------------------------
    // 2. Synapse Array (The Memory)
    // ---------------------------------------------------------
    // Note: We use a simplified single-port behavior here. 
    // STDP updates happen "on the fly" during the read cycle.
    synapse_array #(
        .NUM_NEURONS(NUM_NEURONS),
        .NUM_INPUTS(NUM_INPUTS),
        .WEIGHT_BITS(WEIGHT_BITS)
    ) u_synapse_mem (
        .i_clk(i_clk),
        .i_we(mem_we), // Write Enable from STDP
        .i_addr_in(i_input_id), // Current Input ID being processed
        .i_addr_n(router_n_addr), // Current Neuron being processed
        .i_w_data(w_data_write), // New weight from STDP
        .o_w_data(w_data_read)   // Weight to Neuron + STDP
    );

    // ---------------------------------------------------------
    // 3. Neuron Array & STDP Engines (The Core)
    // ---------------------------------------------------------
    genvar i;
    generate
        for (i = 0; i < NUM_NEURONS; i = i + 1) begin : GEN_NEURONS
            
            // Local signals
            wire neuron_enable;
            wire stdp_update_en;
            wire [WEIGHT_BITS-1:0] stdp_new_weight;
            
            // Enable this specific neuron only when Router selects it
            assign neuron_enable = (router_n_sel == i) && router_we;

            // 3a. LIF Neuron
            lif_neuron #(
                .WIDTH(16),
                .THRESHOLD(16'd1000)
            ) u_lif (
                .i_clk(i_clk),
                .i_rst_n(i_rst_n),
                .i_enable(neuron_enable),
                .i_synaptic_current({8'b0, w_data_read}), // Zero pad 8-bit weight to 16-bit
                .o_spike(o_neuron_spikes[i])
            );

            // 3b. STDP Engine
            // Only active when this neuron is being accessed by the router
            wire stdp_active = neuron_enable; 
            
            stdp_engine #(
                .WEIGHT_BITS(WEIGHT_BITS)
            ) u_stdp (
                .i_clk(i_clk),
                .i_rst_n(i_rst_n),
                .i_pre_spike(stdp_active), // "Input arrived at this synapse"
                .i_post_spike(o_neuron_spikes[i]),
                .i_current_weight(w_data_read),
                .o_new_weight(stdp_new_weight),
                .o_update_en(stdp_update_en)
            );
            
            // Tri-state Mux logic for shared write bus (Conceptual)
            // In synthesis, this flat loop requires a proper MUX.
            // For behavioral simulation, we trust 'neuron_enable' is one-hot.
            assign w_data_write = stdp_active ? stdp_new_weight : {WEIGHT_BITS{1'bz}};
            assign mem_we       = stdp_active ? stdp_update_en : 1'bz;

        end
    endgenerate

endmodule