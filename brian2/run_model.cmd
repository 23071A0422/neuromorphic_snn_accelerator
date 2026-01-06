@echo off
echo Running Brian2 SNN Simulation...
python brian2\snn_mnist.py
if %errorlevel% neq 0 (
    echo Simulation Failed! Check if brian2/sklearn is installed.
    exit /b %errorlevel%
)
echo Done. Check brian2/accuracy_plot.png