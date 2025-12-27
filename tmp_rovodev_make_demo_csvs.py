import os
import numpy as np
from repair_analyzer import generate_demo_data

out_dir = 'sample_data'
os.makedirs(out_dir, exist_ok=True)
fs = 1000.0
orig, dmg, rep = generate_demo_data(fs=fs, duration=5.0, sensors=4, seed=123)
header = 'sensor1,sensor2,sensor3,sensor4\n'
for name, data in [('original.csv', orig), ('damaged.csv', dmg), ('repaired.csv', rep)]:
    with open(os.path.join(out_dir, name), 'w') as f:
        f.write(header)
        np.savetxt(f, data, delimiter=',', fmt='%.6f')
print('Generated dummy CSVs in sample_data/: original.csv, damaged.csv, repaired.csv')
