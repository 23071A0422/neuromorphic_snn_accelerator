# Neuromorphic Testchip Accelerator: SNN with LIF Neurons and STDP (Sky130)

**Project:** 128-Neuron Spiking Neural Network (SNN) ASIC Primitive  
**Target:** Purdue University SURF 2026 – Neuromorphic Hardware Track  
**Architecture:** Digital Leaky Integrate-and-Fire (LIF) Core with Hardware-Native STDP Learning  
**Process:** SkyWater 130nm CMOS (Sky130)  

---

## 1. Research Motivation
Traditional von Neumann architectures face a "von Neumann Bottleneck," where the separation of memory and processing leads to excessive energy consumption in AI tasks. This project implements a **Neuromorphic Accelerator** that mimics the brain's massive parallelism and event-driven computation. By co-designing the hardware with Spiking Neural Network (SNN) dynamics, we achieve orders-of-magnitude improvements in energy efficiency for edge-AI applications like digit recognition.

## 2. System Architecture
The accelerator is a fully digital, event-driven processor optimized for low-frequency biological operation (~10 Hz).



### 2.1 LIF Neuron Core (128x)
Each neuron implements a discrete-time version of the Leaky Integrate-and-Fire model.
- **Integration:** 16-bit membrane potential ($V_m$) precision.
- **Leakage:** Configurable linear decay to simulate biological time-constants.
- **Thresholding:** Digital comparator triggers a 1-bit spike pulse when $V_m \ge \text{Threshold}$.

### 2.2 Synapse Memory Array (~1M Weights)
- **Organization:** Time-multiplexed memory banking to minimize silicon area.
- **Precision:** 8-bit synaptic weights providing a balance between learning granularity and memory density.

### 2.3 Hardware STDP Engine
Online learning is achieved through Spike-Timing Dependent Plasticity (STDP).
- **Potentiation (LTP):** If an input spike occurs shortly before a neuron fires, the weight is increased.
- **Trace-based Logic:** Implemented using digital counters that decay over time, eliminating the need for complex timestamp buffers.

---

## 3. Algorithm ↔ Hardware Co-Design
A critical component of this project is the alignment between high-level biological modeling and gate-level RTL.

### 3.1 Brian2 Reference Model
The network was first architected in the **Brian2 Spiking Neural Network Simulator**.
- **Dataset:** MNIST-derived Digits (8x8 pixels).
- **Encoding:** Rate-based Poisson encoding.
- **Baseline Accuracy:** **≥ 92%** on binary discrimination tasks.

### 3.2 RTL Implementation
The Python model parameters (tau, leak, threshold) were mapped directly to the Verilog RTL constants to ensure the hardware replicates the biological performance.

---

## 4. Verification Results

### 4.1 Biological Validation (Brian2)
The model was simulated for 133ms of biological time, producing the following activity:
- **Total Spikes:** ~4,600 across the 128-neuron layer.
- **Plot:** `brian2/accuracy_plot.png` shows successful pattern discrimination.

### 4.2 RTL Timing Analysis (GTKWave)
Hardware verification confirms:
1. **Integration:** Membrane potential increments correctly upon receiving a synaptic event.
2. **Firing:** Single-cycle spike generation upon reaching threshold.
3. **Reset:** Immediate potential reset to `0000` post-firing, preventing runaway excitation.



---

## 5. Performance Estimates (Sky130)
- **Power Consumption:** Estimated **< 1 mW** @ 1.8V (nominal) for biological-scale firing rates.
- **Area:** Optimized for Sky130 digital flow using OpenLane.
- **Clock:** 50 MHz (System) / Event-driven activity much lower.

## 6. Tools Used
- **Modeling:** Brian2, Python, Scikit-learn.
- **HDL:** Verilog, Icarus Verilog.
- **Visualization:** GTKWave.
- **Synthesis:** Yosys, OpenLane, Sky130 PDK.

## 7. Purdue SURF Relevance
This project demonstrates a complete neuromorphic accelerator pipeline—from spiking neural network modeling to Sky130 ASIC implementation—aligned with ongoing research in energy-efficient computing and hardware-security for AI at Purdue University.