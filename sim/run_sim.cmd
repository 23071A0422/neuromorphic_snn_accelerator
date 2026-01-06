@echo off
echo Compiling RTL...
iverilog -o sim/snn_sim.vvp rtl/lif_neuron.v rtl/synapse_array.v rtl/stdp_engine.v rtl/event_router.v rtl/top.v sim/tb_top.v

if %errorlevel% neq 0 (
    echo Compilation Failed!
    exit /b %errorlevel%
)

echo Running Simulation...
vvp sim/snn_sim.vvp

echo Opening Waveforms...
gtkwave sim/waves.vcd