# Methods, settings and circuit

## The simulated signals

Offline, `partie1_generation_signaux.m` creates three days at one reading per minute, twice: once as a reference to learn from, once to test on.

| Sensor | Model | Noise (standard deviation) |
|---|---|---|
| Temperature | `23 + 4·sin(2π(t−9)/24)` °C | 0.3 °C |
| Humidity | `55 − 1.5·(T−23)` %, so it falls when temperature rises | 1 % |
| Light | `max(0, 800·sin(2π(t−6)/24))` lux, daylight from 6 h to 18 h | 15 lux |

`partie2_injection_anomalies.m` then adds six faults at known positions:

| # | Fault | Readings | Detected | Seen by |
|---|---|---|---|---|
| 1 | three temperature spikes, +10 °C | 3 | 100 % | M1, M2, M4 |
| 2 | missing humidity values | 11 | 100 % | M1 |
| 3 | light sensor stuck | 301 | 96 % | M3 |
| 4 | humidity drift, 0 to +25 % | 301 | 87 % | M4, then M1 |
| 5 | temperature jump, +6 °C | 201 | 100 % | M1, M4 |
| 6 | light at night, +600 lux | 51 | 4 % | noise only: 2 readings |

## The four methods

| | Offline | Online | Live (one reading every 2 s) |
|---|---|---|---|
| **Calibration** | separate 3-day reference | first 2 days | first 30 readings (1 min) |
| **M1** range | 16–30 °C, 35–75 %, 0–1000 lux | 5–40 °C, 10–95 %, 0–1500 lux | as online |
| **M2** gap to the moving median | centred 31 min window, 5 σ | past 15 min, 7 σ, σ follows the last hour | past 30 s, 7 σ |
| **M3** stuck | standard deviation over 15 min below 10 % of the normal noise | 10 identical readings | 3 times the longest constant run seen in calibration, at least 10 |
| **M4** Mahalanobis | above the 99.5th percentile of the reference | above 1.5 × the 99.7th percentile, 3 times in a row | as online |

- **M2** uses `σ = 1.4826 · median(|r − median(r)|)`, which a few outliers cannot distort.
- **M4** measures how unusual the three values are *together*: `d = √(zᵀ S⁻¹ z)`, with `z` the normalised readings and `S` their covariance during calibration. A 25 °C reading is normal, and so is 65 % humidity, but not both at once here.
- Offline windows are centred, so they use future readings. Online and live, only the past is used.
- Live, a sensor that never moved during calibration cannot be judged by M3, which is switched off for it. This always happens in Proteus, where values are constant.

## Why M2 scores so low

It is not meant to catch long faults: it sees a jump begin, then the median catches up. Its false alarms all come from light. At night the signal is cut at zero, which hides half of the noise, so a single σ for the whole day (6.5 lux instead of 15) sets the threshold too low for daytime.

## Circuit

| From | To |
|---|---|
| DHT22 data | Arduino D2, with a 10 kΩ pull-up to 5 V |
| Light-dependent resistor | between 5 V and A0 |
| 10 kΩ resistor | between A0 and ground |
| Arduino D1 (TX), D0 (RX) | serial port, 9600 baud |

The Arduino sends the raw value `N` of A0 (0 to 1023). MATLAB converts it to lux from the divider and the resistor model used in Proteus: `R = 10 kΩ · (1023 − N)/N`, then `R = 127410 · E^(−0.8582)`.

The Proteus project file is not included. To rebuild it, set the DHT22's *Time Select Low* to 1 ms: with the default 18 ms it never answers the Arduino library and the program prints `nan`.
