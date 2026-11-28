# Edge cases from the main Monte Carlo experiment

These are qualitative examples taken from `matlab/monteCarloScenarioNoisyResults.mat`, the experiment behind `noisyBoxplot`. Every number below was recomputed from the trial's random draws, and the system cost matches the saved result exactly. To reproduce, run `replayTrial([596 413 565])` in `matlab/`.

## Common settings

| Parameter | Value |
|---|---|
| Vehicles | $N = 5$; misreporting set $\mathcal M = \{2, 4\}$ |
| Minimum separation | $s_{\min} = 2$ |
| Surveillance | $\tilde\tau_i = \tau_i + \xi_i$, $\xi_i \sim \mathcal N(0, (\varepsilon/2.5758)^2)$ |
| Screening | if $\lvert\hat\tau_i - \tilde\tau_i\rvert > \varepsilon$, the report is replaced by $\tilde\tau_i$ and $\lambda_i = 0$ (robust coordinators only) |
| Full confidence | $\lambda = [1, 0, 1, 0, 1]$: trusts vehicles 1, 3 and 5, and distrusts $\mathcal M$ (called Oracle in older files) |
| Non-robust | $\lambda = [1, 1, 1, 1, 1]$: trusts every report, no screening |
| Malicious | $\delta_{\mathcal M}$ maximizes the true system cost $\sum_i (a_i - \tau_i)^2$ over $\lvert\delta_i\rvert \le \varepsilon$, computed separately for each coordinator |
| Landing order | sort of the (screened) reports; the QP then assigns times within that order |

## Case A (trial 596): undetected lie, the robust rule alone removes the damage

This is the case to show when the question is whether the robust rule helps **without** screening. No lie is flagged, and the landing order is the same in all four runs. The entire gain comes from the assigned times.

**Scenario.** $\varepsilon = 1.2421$ ($\sigma = 0.4822$), $\mathrm{std}(\tau)/\varepsilon = 2.26$.

| Vehicle | 1 | **2 (M)** | 3 | **4 (M)** | 5 |
|---|---|---|---|---|---|
| True arrival $\tau$ | 4.8323 | 9.8690 | 7.5457 | 2.4860 | 5.3839 |
| Surveillance error $\xi$ | −0.0571 | −0.2975 | −0.0044 | −0.0850 | −0.0892 |
| Radar estimate $\tilde\tau$ | 4.7752 | 9.5714 | 7.5413 | 2.4010 | 5.2947 |

True landing order: 4 → 1 → 5 → 3 → 2. The two misreporting vehicles are at the **ends** of the queue: vehicle 4 lands first and vehicle 2 lands last.

**Malicious reporting.**

| | Non-robust | Full confidence |
|---|---|---|
| Lies $\delta_2, \delta_4$ | +1.2421, −1.2421 (full $\pm\varepsilon$) | −0.2521, −0.2521 (no lie helps) |
| Reports $\hat\tau_2, \hat\tau_4$ | 11.1111, 1.2439 | 9.6168, 2.2339 |
| $\lvert\hat\tau - \tilde\tau\rvert$ for vehicles 2, 4 | 1.540, 1.157 (no screening) | 0.045, 0.167 (not flagged) |
| Landing order | 4 → 1 → 5 → 3 → 2 | 4 → 1 → 5 → 3 → 2 |

| Vehicle | 1 | **2 (M)** | 3 | **4 (M)** | 5 | $J$ |
|---|---|---|---|---|---|---|
| $\tau$ | 4.83 | 9.87 | 7.55 | 2.49 | 5.38 | |
| $a$, Non-robust | 3.92 | **11.11** | 7.92 | **1.24** | 5.92 | **4.35** |
| $a - \tau$ | −0.91 | **+1.24** | +0.38 | **−1.24** | +0.54 | |
| $a$, Full confidence | 3.95 | 9.95 | 7.95 | 1.95 | 5.95 | **1.56** |
| $a - \tau$ | −0.89 | +0.08 | +0.40 | −0.54 | +0.56 | |

**Honest reporting.** Non-robust gives $J = 1.53$ and Full confidence gives $J = 1.56$. The price of robustness is +0.03.

**What happens.**
- **Non-robust.** A vehicle at the end of the queue has no neighbor to push against, so the schedule assigns its reported time exactly ($a_2 = \hat\tau_2$, $a_4 = \hat\tau_4$). Each lie moves the vehicle by the full $\varepsilon$, and the cost rises from 1.53 to 4.35, about 2.8 times the honest cost.
- **Full confidence.** The suspected vehicles are scheduled on the radar estimate $\tilde\tau$ with the $\varepsilon$ margin, so their reports affect only the order. In this scenario no lie within $\pm\varepsilon$ can change the order. As a result, every lie is harmless: the malicious cost (1.56) equals the honest cost (1.56).
- **Screening plays no role.** The non-robust coordinator does not screen, and the robust coordinator's attacker stays inside $\varepsilon$ and is not flagged.

**Caption suggestion.** "An undetected misreport by vehicles at the ends of the queue shifts their assigned times by the full $\varepsilon$ under the nominal rule (cost 1.53 → 4.35). The robust rule schedules the suspected vehicles on the surveillance estimate, so the misreport has no effect (cost 1.56 under both honest and malicious reporting)."

## Case B (trial 413): same mechanism, second example

$\varepsilon = 1.2472$ ($\sigma = 0.4842$), $\mathrm{std}(\tau)/\varepsilon = 2.23$. No lie is flagged, and the order is 2 → 3 → 5 → 1 → 4 in all runs. The misreporting vehicles are again first (vehicle 2) and last (vehicle 4).

| Vehicle | 1 | **2 (M)** | 3 | **4 (M)** | 5 |
|---|---|---|---|---|---|
| $\tau$ | 6.4832 | 0.7411 | 3.7547 | 8.0381 | 4.3347 |
| $\tilde\tau$ | 7.3123 | 0.8972 | 3.7490 | 7.3057 | 4.3634 |

| | Honest | Malicious | Lies $\delta_2, \delta_4$ |
|---|---|---|---|
| Non-robust | 1.73 | **4.33** | −1.2472, +1.2472 |
| Full confidence | 1.79 | **1.79** | −0.2572, −0.2572 (no effect) |

## Case C (trial 565): detected lie that reorders the queue

This case is for contrast: the gain here comes from **screening**, not from the robust rule.

$\varepsilon = 1.1466$, $\mathrm{std}(\tau)/\varepsilon = 1.83$. Vehicles 2, 3, 4 and 5 arrive within 4.1–6.3, which is congested.

| Vehicle | 1 | **2 (M)** | 3 | **4 (M)** | 5 |
|---|---|---|---|---|---|
| $\tau$ | 0.9142 | 6.2568 | 5.5053 | 4.0737 | 5.2138 |
| $\tilde\tau$ | 1.0909 | 6.9265 | 4.9986 | 4.0409 | 5.6918 |
| Malicious report $\hat\tau$ | 0.9142 | 5.1102 | 5.5053 | 5.2202 | 5.2138 |

| | Landing order | $a$ (vehicles 1–5) | $J$ |
|---|---|---|---|
| Non-robust, honest | 1 → 4 → 5 → 3 → 2 | 0.39, 8.39, 6.39, 2.39, 4.39 | 9.12 |
| Non-robust, malicious | 1 → **2** → 5 → **4** → 3 | 0.39, 2.39, 8.39, 6.39, 4.39 | **29.59** |
| Full confidence, malicious (both lies flagged) | 1 → 4 → 5 → 3 → 2 | 0.52, 8.52, 6.52, 2.52, 4.52 | **9.20** |

Under non-robust, vehicle 2 jumps the queue and is moved 3.9 earlier, and vehicle 3 is pushed to the last slot. Under Full confidence, both lies satisfy $\lvert\hat\tau - \tilde\tau\rvert > \varepsilon$ and are replaced by the radar estimates, which restores the true order.

## How the cases fit together

| | Case A/B (undetected) | Case C (detected) |
|---|---|---|
| What the lie exploits | the **timing** of a vehicle without a close neighbor | the **landing order** in a congested queue |
| What protects | the robust rule (schedules on $\tilde\tau \pm \varepsilon$) | screening (restores the order) |
| Size of gain | 4.35 → 1.56 (−64%) | 29.59 → 9.20 (−69%) |
| Limitation | — | an undetected lie that changes the order cannot be undone by the robust rule, because the order comes from the reports |

Across the 1000 trials, trials with at least one detected lie account for 83–91% of the total gain under malicious reporting. Case A shows that the robust rule also protects on its own when the lie targets timing rather than order.
