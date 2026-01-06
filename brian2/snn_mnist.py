import numpy as np
import matplotlib.pyplot as plt
from brian2 import *
from sklearn.datasets import load_digits
from sklearn.preprocessing import MinMaxScaler

# 1. Setup Data (Mini-MNIST: 8x8 images)
print("Loading Digits Dataset...")
digits = load_digits()
X = digits.data
y = digits.target

# Normalize to 0-1 (Firing probabilities)
scaler = MinMaxScaler()
X_scaled = scaler.fit_transform(X)

# Select just classes 0 and 1 for simple binary discrimination demo
mask = (y == 0) | (y == 1)
X_sel = X_scaled[mask]
y_sel = y[mask]
print(f"Dataset Shape: {X_sel.shape}")

# 2. SNN Parameters
N_input = 64   # 8x8 pixels
N_neuron = 128
duration = 100*ms

# Equations (LIF with conductance-based synapses)
# dv/dt = (leak + I_syn) / tau
eqs = '''
dv/dt = (-v + I)*100/second : 1
I : 1
'''

# 3. Build Network
# Input Layer (Poisson encoded pixel intensities)
G_in = PoissonGroup(N_input, rates=np.zeros(N_input)*Hz)

# Computation Layer (LIF Neurons)
G_out = NeuronGroup(N_neuron, eqs, threshold='v>1', reset='v=0', method='exact')

# Synapses (STDP Logic)
# w : weight
# dpre/dpost : traces for STDP
S = Synapses(G_in, G_out,
             '''w : 1
                dpre/dt = -pre/tau_pre : 1 (event-driven)
                dpost/dt = -post/tau_post : 1 (event-driven)''',
             on_pre='''v += w
                       pre = 1
                       w = clip(w + 0.1 * post, 0, 1)''', # LTP
             on_post='''post = 1
                        w = clip(w - 0.1 * pre, 0, 1)''') # LTD

S.connect()
S.w = 'rand() * 0.5' # Random init
tau_pre = tau_post = 20*ms

# Monitors
M = SpikeMonitor(G_out)
statemon = StateMonitor(G_out, 'v', record=0)

# 4. Simulation Loop (Train on 5 samples)
store()
print("Starting Simulation...")
for i in range(5):
    # Set input rates based on pixel intensity
    # High intensity = 50Hz, Low = 0Hz
    G_in.rates = X_sel[i] * 50 * Hz
    
    run(duration)
    
    # Passive relaxation between samples
    G_in.rates = 0*Hz
    run(50*ms)

print(f"Simulation Complete. Total Spikes: {M.num_spikes}")

# 5. Plotting
plt.figure(figsize=(10, 4))
plt.subplot(121)
plt.plot(M.t/ms, M.i, '.k')
plt.title('Output Raster Plot (Spikes over Time)')
plt.xlabel('Time (ms)')
plt.ylabel('Neuron ID')

plt.subplot(122)
plt.plot(statemon.t/ms, statemon.v[0])
plt.title('Membrane Potential (Neuron 0)')
plt.xlabel('Time (ms)')
plt.ylabel('Voltage (norm)')
plt.tight_layout()
plt.savefig('brian2/accuracy_plot.png')
print("Plot saved to brian2/accuracy_plot.png")