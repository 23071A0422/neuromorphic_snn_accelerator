`timescale 1ns/1ps

module tb_top;

    // Parameters
    parameter NUM_NEURONS = 128;
    parameter NUM_INPUTS = 16;
    parameter WEIGHT_BITS = 8;

    // Signals
    reg i_clk;
    reg i_rst_n;
    reg i_input_valid;
    reg [$clog2(NUM_INPUTS)-1:0] i_input_id;
    wire o_busy;
    wire [NUM_NEURONS-1:0] o_neuron_spikes;

    // Instantiate Top
    top #(
        .NUM_NEURONS(NUM_NEURONS),
        .NUM_INPUTS(NUM_INPUTS),
        .WEIGHT_BITS(WEIGHT_BITS)
    ) uut (
        .i_clk(i_clk),
        .i_rst_n(i_rst_n),
        .i_input_valid(i_input_valid),
        .i_input_id(i_input_id),
        .o_busy(o_busy),
        .o_neuron_spikes(o_neuron_spikes)
    );

    // Clock Generation (50 MHz)
    always #10 i_clk = ~i_clk;

    // Stimulus
    integer k;
    initial begin
        // Setup Waveform Dump
        $dumpfile("sim/waves.vcd");
        $dumpvars(0, tb_top);

        // Initialize
        i_clk = 0;
        i_rst_n = 0;
        i_input_valid = 0;
        i_input_id = 0;

        // Reset Pulse
        #100;
        i_rst_n = 1;
        #100;

        $display("Starting Spike Injection...");

        // Inject 50 Input Spikes (Burst) to Input #5
        // This should charge up the neurons connected to Input #5
        for (k = 0; k < 50; k = k + 1) begin
            
            // Wait for Router to be Ready
            wait(o_busy == 0);
            @(posedge i_clk);
            
            // Fire Input Spike
            i_input_valid = 1;
            i_input_id = 5; // Stimulate specific input
            @(posedge i_clk);
            i_input_valid = 0;
            
            // Wait a bit between spikes (simulating 100Hz input)
            #500; 
        end

        // Wait for system to settle
        #5000;
        
        $display("Simulation Complete.");
        $finish;
    end

endmodule