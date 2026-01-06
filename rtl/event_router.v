/*
 * Module: event_router
 * Description: Time-multiplexed event dispatcher.
 * * Operation:
 * 1. Waits for Valid Input Spike (i_input_valid).
 * 2. Iterates through all Neurons (0 to 127).
 * 3. Fetches weight from Synapse Array.
 * 4. Delivers weight to the specific Neuron.
 */

module event_router #(
    parameter NUM_NEURONS = 128,
    parameter NUM_INPUTS = 16
)(
    input  wire        i_clk,
    input  wire        i_rst_n,
    
    // Input Interface (Spike Event)
    input  wire        i_input_valid,
    input  wire [$clog2(NUM_INPUTS)-1:0] i_input_id,
    output reg         o_router_busy, // High while processing a spike

    // Synapse Memory Interface
    output reg  [$clog2(NUM_NEURONS)-1:0] o_mem_n_addr,
    
    // Neuron Array Interface
    output reg  [$clog2(NUM_NEURONS)-1:0] o_neuron_sel, // Which neuron to update?
    output reg         o_neuron_we  // Write Enable (Inject Current)
);

    // State Machine
    localparam S_IDLE    = 2'd0;
    localparam S_PROCESS = 2'd1;
    localparam S_DONE    = 2'd2;

    reg [1:0] state;
    reg [$clog2(NUM_NEURONS)-1:0] neuron_cnt;

    always @(posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            state <= S_IDLE;
            neuron_cnt <= 0;
            o_router_busy <= 0;
            o_neuron_we <= 0;
            o_mem_n_addr <= 0;
        end else begin
            // Default
            o_neuron_we <= 0;

            case (state)
                S_IDLE: begin
                    o_router_busy <= 0;
                    neuron_cnt <= 0;
                    if (i_input_valid) begin
                        state <= S_PROCESS;
                        o_router_busy <= 1;
                    end
                end

                S_PROCESS: begin
                    // 1. Set Address for current Neuron + Input ID (Handled by Top)
                    o_mem_n_addr <= neuron_cnt;
                    
                    // 2. Select Neuron to receive data
                    o_neuron_sel <= neuron_cnt;
                    
                    // 3. Enable Write (Inject Current)
                    o_neuron_we <= 1'b1; 

                    // 4. Loop Logic
                    if (neuron_cnt == NUM_NEURONS - 1) begin
                        state <= S_IDLE; // Done with this input spike
                    end else begin
                        neuron_cnt <= neuron_cnt + 1;
                    end
                end
            endcase
        end
    end

endmodule