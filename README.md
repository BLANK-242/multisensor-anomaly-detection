# Anomaly detection on three sensors

*[Version française](README.fr.md)*

A broken sensor rarely goes silent. It keeps sending numbers, and the numbers look plausible. This project watches a temperature, a humidity and a light sensor and raises an alarm when a reading cannot be trusted: spikes, missing values, a stuck sensor, slow drifts, sudden jumps.

It combines four simple methods that each catch a different kind of fault, in plain MATLAB with no toolbox. The same methods run offline on recorded data, online one reading at a time, and live on the text an Arduino sends over a serial port.

![Three days of simulated signals with six injected faults](docs/images/injected_faults.png)

*Three simulated days of temperature, humidity and light. The orange zones are the injected faults: 1 spikes, 2 missing values, 3 stuck light sensor, 4 humidity drift, 5 temperature jump, 6 light at night.*

Team course project (data acquisition and actuators), Master's in Intelligent Industrial Systems (S2I), ENSIAS, 2026-2027. The owner of this repository contributed to it.

**All results come from simulations. Nothing was measured on real sensors.**

## Results

**Offline**: 4,320 readings, 868 of them faulty.

| Method | Catches | Precision | Recall | F1 |
|---|---|---|---|---|
| M1 normal range | out-of-range and missing values | 1.00 | 0.26 | 0.42 |
| M2 gap to the moving median | spikes, start of a jump | 0.19 | 0.02 | 0.03 |
| M3 stuck sensor | a signal that stops moving | 0.99 | 0.33 | 0.50 |
| M4 Mahalanobis distance | sensors that contradict each other | 0.97 | 0.54 | 0.69 |
| **All four together** (one alarm is enough) | | **0.90** | **0.88** | **0.89** |

Over 100 other random draws, the combined F1 stays between 0.87 and 0.92.

**Online**, with faults of random type, time and size that the detector knows nothing about: over 80 simulated runs, an alarm occurred during 89 % of the 900 faults (87 % once the alarms that would have gone off anyway are removed). It depends a lot on the fault:

| Cut-off | Stuck | Corrupted line | Spike | Jump | Slow drift |
|---|---|---|---|---|---|
| 100 % | 100 % | 100 % | 95 % | 87 % | 57 % |

![Online monitoring of one simulated run](docs/images/online_monitoring.png)

*One online run. Orange: the real fault, hidden from the detector. Red: alarms. The dashed line ends the two-day calibration.*

### Limits

- **Slow drifts are the weak point**, and a drift is only noticed once it has grown.
- **Light at night goes unnoticed** (fault 6, 2 % on average). 600 lux is a normal value and no method knows the time of day.
- **M2 gives false alarms on light**: 69 of the 83 offline ones. It uses one noise estimate for day and night.
- **Online scores vary widely from one run to the next**: per-reading F1 from 0.09 to 0.94 (median 0.50), and 0.5 to 15 % of normal readings in false alarm (median 1.5 %).
- The detector is tested on the simulator it was designed with, so expect lower scores on real sensors.

## How it works

```mermaid
flowchart LR
    S[Temperature, humidity, light] --> C[Learn normal behaviour<br/>on a calibration period]
    C --> M1[M1 normal range]
    C --> M2[M2 gap to the<br/>moving median]
    C --> M3[M3 stuck sensor]
    C --> M4[M4 Mahalanobis<br/>distance]
    M1 --> O{at least<br/>one alarm?}
    M2 --> O
    M3 --> O
    M4 --> O
    O -->|yes| A[Alarm, with the<br/>method and sensor]
```

![The four methods on the same three days](docs/images/methods.png)

One alarm is enough because the methods are complementary, not redundant. Asking for two out of four would cut false alarms from 83 to 1, but recall would fall from 0.88 to 0.26. Formulas, thresholds and the reasons behind them are in [`docs/methods.md`](docs/methods.md).

## Run it

**With MATLAB** R2019b or later, no toolbox needed. In the `matlab/` folder:

```matlab
tester_tout
```

It runs the three programs in one to two minutes and ends with `13 verifications OK sur 13`.

**Without MATLAB**, using [GNU Octave](https://octave.org) with its `statistics` package, and Python 3:

```bash
git clone https://github.com/BLANK-242/multisensor-anomaly-detection.git
cd multisensor-anomaly-detection
python octave/preparer_octave.py matlab octave_copy
cd octave_copy
octave-cli --eval tester_tout
```

Octave draws other random numbers, so its scores are close to the table above but not identical.

| Command | What it does |
|---|---|
| `lancer_tout` | offline: signals, faults, four methods, scores |
| `simulation_anomalies` | online: random faults, one reading at a time |
| `surveillance_directe` | live: replays a recorded stream, or reads the serial port |
| `analyses_complementaires` | the numbers behind the limits (run `lancer_tout` first) |
| `figures_synthese` | redraws the figures (run the first three first) |
| `bash octave/lancer_robustesse.sh matlab robustness` | the 100 offline and 80 online draws, from the root folder with Octave |

Code comments, figures and output are in French.

## The Arduino side

![Proteus simulation of the circuit](docs/images/proteus_schematic.jpg)

[`detectionano.ino`](arduino/detectionano/detectionano.ino) sends one line every 2 s, for example `27.0,60.0,902`: temperature, humidity, raw light value. The wiring is in [`docs/methods.md`](docs/methods.md#circuit).

| Part | Status |
|---|---|
| Circuit in Proteus 8.13 | simulated; the recorded lines trigger the expected alarms once replayed |
| Arduino program | compiled for the Uno and run in an emulator, never on a board |
| Live monitoring from a file | tested with MATLAB R2026b and Octave |
| Live monitoring from a serial port | **not tested** |

## Layout

| Folder | Content |
|---|---|
| `matlab/` | the programs and three sample streams |
| `arduino/` | the Arduino sketch (needs Adafruit's DHT library) |
| `octave/` | runs everything without MATLAB, plus the robustness study |
| `results/` | saved outputs: MATLAB R2026b, Octave test and robustness study, Proteus, Arduino emulator |
| `docs/` | methods, circuit, images |

## Rights

© 2026, the project's authors. No open-source licence has been chosen, so the code is here to read. To reuse it, open an issue.
