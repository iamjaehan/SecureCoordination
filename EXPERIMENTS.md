# Experiments and results

This file summarizes the experimental setup and the results behind the paper figures in `matlab/for_paper/`, and how they should be read. The exact mathematical specification is in [FORMULATION.md](FORMULATION.md). All numbers below come from the main run (`matlab/monteCarloScenarioNoisyResults.mat`, 1000 trials), except Section 4.8, which comes from the optimized-order variant (`matlab/monteCarloScenarioNoisyOrderOptResults.mat`, same 1000 scenarios).

## 1. Question

A vertiport coordinator assigns landing times from self-reported arrival times, which may be false, and from an independent but imprecise surveillance estimate. **Does the robust sequencing rule pay off, and at what price?** We compare it with the nominal (non-robust) rule across four kinds of reporting behavior.

## 2. Setup

| Item | Setting |
|---|---|
| Vehicles | $N = 5$, true arrival times $\tau_i \sim \mathcal U(0, 10)$, minimum separation $s_{\min} = 2$ |
| Surveillance | $\tilde\tau_i = \tau_i + \xi_i$, $\xi_i \sim \mathcal N(0, (\varepsilon/2.576)^2)$; $\varepsilon \sim \mathcal U(0.25, 1.25)$ is the 99% error band |
| Who can misreport | $\mathcal M = \{2, 4\}$, within $\lvert\delta_i\rvert \le \varepsilon$ |
| Detection | a report with $\lvert\hat\tau_i - \tilde\tau_i\rvert > \varepsilon$ is discarded, and the vehicle is scheduled on surveillance alone (robust coordinators only) |
| Rule | landing order = sorted reports; landing times = robust QP of paper Eq. 10 with trust weights $\lambda$ |
| Metric | true system cost $J_{\text{sys}} = \sum_i (a_i - \tau_i)^2$, compared trial by trial |
| Trials | 1000 random scenarios; every coordinator and behavior sees the same draws |

**Coordinators.** $\lambda$ is the coordinator's trust in each report. $\|\Delta\lambda\|$ is its distance from the oracle's trust vector.

| Name | $\lambda$ | $\|\Delta\lambda\|$ | Meaning |
|---|---|---|---|
| `Oracle` | $[1,0,1,0,1]$ | 0.00 | knows which vehicles can misreport |
| `Imprecise-0.3` | $[0.7,0.3,0.7,0.3,0.7]$ | 0.67 | right direction, soft trust |
| `Imprecise-0.6` | $[0.4,0.6,0.4,0.6,0.4]$ | 1.34 | wrong direction: distrusts the truthful vehicles more |
| `Non-robust` | $[1,1,1,1,1]$ | 1.41 | trusts every report, uses no surveillance; **the baseline** |

**Behaviors of the vehicles in $\mathcal M$.**

| Name | Definition |
|---|---|
| Malicious | joint lie that maximizes the system cost |
| Self-interested | each liar minimizes its own cost, assuming the others are truthful (myopic best response) |
| Random | lie drawn uniformly in $[-\varepsilon, \varepsilon]$ |
| Honest | truthful |

**Surveillance resolution.** We define the surveillance resolution as $\mathrm{std}(\tau)/\varepsilon$, the spread of arrivals measured in units of the surveillance error band. Large values mean surveillance is fine compared with the gaps between vehicles; small values mean it is coarse relative to congestion. Across trials it ranges from 0.55 to 15, with quartile edges 2.66, 3.59 and 5.40.

## 3. Figures (`matlab/for_paper/`; the noisy-surveillance figures are in `nrWithoutRadar/`, where non-robust uses no radar screening, and `nrWithRadar/`, where every coordinator screens, with the same file names)

| File | Content | Suggested caption note |
|---|---|---|
| `noisyBoxplot` | **Main result.** Per-trial system cost divided by the non-robust cost, for each behavior and coordinator | Below 1 = robust is better. Box = interquartile range, red line = median of per-trial ratios, diamond = ratio of mean costs. Dots are individual trials |
| `noisyScatter` | Raw system cost (not normalized) against $\mathrm{std}(\tau)/\varepsilon$, one panel per behavior, all four coordinators | Log x-axis; cost falls as arrivals spread out relative to the error band |
| `exactBoxplot` | Same as `noisyBoxplot` but with exact surveillance ($\tilde\tau = \tau$), no detection | Robustness check |
| `epsAllocBoxplot`, `epsAllocScatter` | Earlier experiment in which the coordinator also allocated $\varepsilon$ after receiving the reports | Not part of the main story (see Section 6) |
| `nrWithoutRadarOrderOpt/noisy{Boxplot,Scatter,Gini}` | Same as `nrWithoutRadar/`, but the landing order is optimized with all-pairs separation ([FORMULATION.md](FORMULATION.md), Section 2.5b) | See Section 4.8 |
| `nrWithoutRadarOrderOpt/edgeCase553_Imp03` | Timeline of trial 553 under the optimized order: malicious vs. truthful reporting, `Non-robust` vs. `Imprecise-0.3`. No report is flagged by screening, so the effect comes from the robust rule alone | The attack raises the non-robust cost from 9.81 to 22.08; under `Imprecise-0.3` it moves only from 10.01 to 10.41 |
| `nrWithoutRadarOrderOpt/edgeCase271_{FC,Imp03}` | Alternatives: trial 271 with `Full confidence` (cost 7.52 under both behaviors) or `Imprecise-0.3` (one lie flagged by screening) | |

All figures are redrawn from saved results by `matlab/plotPaperFigures.m`. Setting `st.baseIdx = 1` there normalizes by `Oracle` instead, which measures the cost of an imprecise $\lambda$ rather than the effect of robustness.

## 4. Results

### 4.1 Mean system cost relative to the non-robust baseline

Ratio of mean costs, which is the diamond in `noisyBoxplot`.

| | Oracle | Imprecise-0.3 | Imprecise-0.6 |
|---|---|---|---|
| Malicious | **0.84** | **0.85** | **0.84** |
| Self-interested | 1.00 | 0.99 | 0.98 |
| Random | 1.01 | 0.99 | 1.00 |
| Honest | 1.06 | 1.03 | 1.03 |

Absolute means: non-robust 8.18 / 6.29 / 5.99 / 5.50 (malicious / self-interested / random / honest); oracle 6.91 / 6.30 / 6.04 / 5.82.

### 4.2 Gain against loss

| | Oracle | Imprecise-0.3 | Imprecise-0.6 |
|---|---|---|---|
| Mean saving under malicious | 1.27 | 1.20 | 1.28 |
| Mean loss under honest | 0.31 | 0.18 | 0.18 |
| Saving / loss | 4.1× | 6.7× | 7.1× |
| Malicious, 10th-percentile ratio (most helped trials) | 0.53 | 0.56 | 0.54 |
| Honest, 90th-percentile ratio (most hurt trials) | 1.36 | 1.19 | 1.17 |
| Break-even attack rate $p^*$ | 20% | 13% | 12% |

$p^*$ = loss / (saving + loss). If a fraction $p > p^*$ of encounters is malicious and the rest honest, robust coordination is better on average. This two-behavior mixture is an illustration only.

### 4.3 Worst case over behaviors

For each trial, take the highest cost over the four behaviors.

| | Mean | 95th pct | 99th pct | Max | CVaR$_{95}$ |
|---|---|---|---|---|---|
| Oracle | 7.06 | 18.7 | 27.0 | 37.2 | 23.53 |
| Imprecise-0.3 | 7.07 | 18.7 | 27.7 | 36.9 | 23.50 |
| Imprecise-0.6 | 7.03 | 18.5 | 27.5 | 36.9 | 23.49 |
| Non-robust | 8.18 | 20.3 | 29.1 | 38.9 | 25.62 |

CVaR$_{95}$ is the mean cost over the 5% most costly scenarios. When the reporting behavior is unknown, the robust coordinators lower the worst case by about 14% in mean and about 8% in CVaR$_{95}$.

### 4.4 Misreporting incentive and detection

Counts are over 2000 opportunities (2 vehicles × 1000 trials).

| | Lies actually sent (self-interested) | Lies caught (malicious) | Truthful reports wrongly flagged |
|---|---|---|---|
| Oracle | 397 | 22% | 1.0% |
| Imprecise-0.3 | 1923 | 28% | 1.0% |
| Imprecise-0.6 | 1999 | 34% | 1.0% |
| Non-robust | 1789 | — (no detection) | — |

### 4.5 Dependence on surveillance resolution

Median per-trial ratio to non-robust, by quartile of $\mathrm{std}(\tau)/\varepsilon$ (coarsest → finest). This table is computed from the saved results; it is not a figure.

| | Q1 (< 2.66) | Q2 | Q3 | Q4 (> 5.40) |
|---|---|---|---|---|
| Malicious, Oracle | 0.90 | 0.87 | 0.89 | 0.96 |
| Malicious, Imprecise-0.6 | 0.89 | 0.87 | 0.90 | 0.97 |
| Honest, Oracle | 1.01 | 1.05 | 1.05 | 1.02 |
| Honest, Imprecise-0.3 | 1.01 | 1.03 | 1.02 | 1.01 |
| Self-interested / Random | ≈ 1.00 in every quartile | | | |

### 4.6 Cost level against resolution (`noisyScatter`)

Raw system cost by quartile of resolution $\mathrm{std}(\tau)/\varepsilon$ (lowest → highest). The 5th percentile marks the lower envelope visible in the scatter.

| | Q1 (< 2.66) | Q2 | Q3 | Q4 (> 5.40) |
|---|---|---|---|---|
| Malicious, Oracle: 5th pct / median | 2.88 / 10.32 | 1.22 / 5.60 | 0.89 / 4.45 | 0.71 / 3.21 |
| Malicious, Non-robust: 5th pct / median | 5.02 / 12.59 | 2.51 / 7.32 | 1.37 / 5.25 | 0.92 / 3.54 |
| Honest, Oracle: 5th pct / median | 2.21 / 8.11 | 1.13 / 4.32 | 0.89 / 3.45 | 0.71 / 3.12 |
| Honest, Non-robust: 5th pct / median | 1.85 / 7.55 | 0.59 / 3.91 | 0.52 / 3.15 | 0.65 / 2.97 |

### 4.7 Tail of the cost distribution: gain under attack against price under truthful reporting

**Absolute cost tails.** Each cell gives p95 / p99 / max / CVaR$_{95}$.

| | Malicious | Honest |
|---|---|---|
| Oracle | 18.34 / 26.38 / 37.24 / 23.11 | 15.38 / 22.38 / 29.55 / 19.40 |
| Imprecise-0.3 | 18.51 / 27.10 / 36.94 / 23.39 | 15.24 / 22.40 / 29.41 / 19.24 |
| Imprecise-0.6 | 18.43 / 26.72 / 36.91 / 23.28 | 15.27 / 22.54 / 29.45 / 19.25 |
| Non-robust | 20.25 / 29.11 / 38.85 / 25.62 | 15.12 / 22.37 / 29.39 / 19.02 |

**CVaR$_{95}$ change relative to non-robust.**

| | Malicious (gain) | Honest (price) | Gain / price |
|---|---|---|---|
| Oracle | −2.51 (−9.8%) | +0.38 (+2.0%) | 6.6× |
| Imprecise-0.3 | −2.23 (−8.7%) | +0.22 (+1.2%) | 10× |
| Imprecise-0.6 | −2.34 (−9.1%) | +0.23 (+1.2%) | 10× |

**Per-scenario extremes.** Saving under malicious is $J^{\text{nom}} - J$; loss under honest is $J - J^{\text{nom}}$.

| | Saving under malicious: p90 / p99 / max | Loss under honest: p90 / p99 / max |
|---|---|---|
| Oracle | 4.19 / 8.71 / 20.39 | 0.83 / 2.52 / 7.24 |
| Imprecise-0.3 | 3.77 / 8.68 / 20.26 | 0.42 / 1.56 / 6.63 |
| Imprecise-0.6 | 4.12 / 8.76 / 20.07 | 0.41 / 1.56 / 6.54 |

### 4.8 Variant: optimized landing order (all-pairs separation)

The landing order is optimized together with the landing times ([FORMULATION.md](FORMULATION.md), Section 2.5b); everything else is unchanged. `Non-robust` is identical to the main run in every trial (its optimal order is always the order sorted by the reports), so it remains the baseline.

**Ratio of mean costs to non-robust** (main run → optimized order; the diamond in `noisyBoxplot`):

| | Oracle | Imprecise-0.3 | Imprecise-0.6 |
|---|---|---|---|
| Malicious | 0.84 → **0.75** | 0.85 → **0.74** | 0.84 → **0.79** |
| Self-interested | 1.00 → 0.97 | 0.99 → 0.95 | 0.98 → 0.95 |
| Random | 1.01 → 1.02 | 0.99 → 0.99 | 1.00 → 1.00 |
| Honest | 1.06 → 1.11 | 1.03 → 1.06 | 1.03 → 1.05 |

Absolute means under the optimized order (malicious / self-interested / random / honest): oracle 6.11 / 6.11 / 6.11 / 6.11; imprecise-0.3 6.05 / 5.96 / 5.92 / 5.85; imprecise-0.6 6.43 / 5.97 / 5.99 / 5.80; non-robust unchanged (8.18 / 6.29 / 5.99 / 5.50).

**Gain against loss** (same definitions as Section 4.2):

| | Oracle | Imprecise-0.3 | Imprecise-0.6 |
|---|---|---|---|
| Mean saving under malicious | 2.07 | 2.13 | 1.76 |
| Mean loss under honest | 0.61 | 0.34 | 0.30 |
| Saving / loss | 3.4× | 6.2× | 5.9× |
| Break-even attack rate $p^*$ | 23% | 14% | 15% |
| Worst case over behaviors, mean (non-robust: 8.18) | 6.11 (−25%) | 6.07 (−26%) | 6.51 (−20%) |

**Misreporting and detection** (2000 opportunities):

| | Lies sent (self-interested) | Lies caught (malicious) |
|---|---|---|
| Oracle | 0 (main run: 397) | 1.4% |
| Imprecise-0.3 | 1928 | 31% |
| Imprecise-0.6 | 1999 | 32% |
| Non-robust | 1789 | — |

Under `Oracle`, malicious lies have no effect on the schedule, so which $\delta$ the attacker picks, and hence the share caught, is arbitrary.

## 5. Interpretation

1. **Robustness pays off under attack.** Against malicious misreporting the robust coordinators cut the mean system cost by about 15% relative to the non-robust one, and roughly halve it in the 10% most affected scenarios.
2. **The benefit does not depend on knowing $\lambda$ precisely.** Even `Imprecise-0.6`, whose trust ordering is inverted, matches the oracle. Performance is lost only when robustness is switched off altogether (`Non-robust`). Its $\|\Delta\lambda\| = 1.41$ should be read as "no robustness", not as "a badly estimated $\lambda$".
3. **The price is paid only under truthful reporting:** 3–6% higher mean cost. Under random and self-interested misreporting, robust and non-robust are on par.
4. **Gain and price are asymmetric.** The mean saving under attack is 4–7 times the mean loss under truthful reporting, so robust coordination is better on average once more than about 12–20% of encounters are adversarial. Independently of that rate, it lowers the worst case over behaviors by about 14% in mean.
5. **The asymmetry grows in the tail.** Over the 5% most costly scenarios (CVaR$_{95}$), robust coordination cuts the cost under malicious reporting by 9–10% (2.2–2.5) and raises it under honest reporting by only 1–2% (0.2–0.4). That is a ratio of 7–10, against 4–7 for the means. At the 99th percentile the cost under honest reporting is virtually unchanged (22.38 for `Oracle` vs. 22.37 for `Non-robust`), while under malicious reporting it drops from 29.1 to 26.4. In the hardest, most congested scenarios, the separation constraints dictate the schedule, so robustness costs almost nothing there but still blocks the attack. Per scenario, the largest saving under attack is about 20, against a largest loss of about 7 under truthful reporting. **The price of robustness is confined to typical scenarios; its protection persists in the most adverse ones.**
6. **Robustness removes the incentive to misreport.** Under `Oracle`, self-interested vehicles lie in only 20% of opportunities, against about 90% under `Non-robust`, because a misreport barely moves their own assigned time.
7. **Robustness matters most at intermediate surveillance resolution.** Both the gain under attack and the price under truthful reporting peak when the arrival spread is about 2.5–5 error bands ($\mathrm{std}(\tau)/\varepsilon \approx 2.5$–$5$). With fine surveillance, lies are too small to matter. With coarse surveillance relative to congestion, the separation constraints dictate most of the schedule. These are relative effects; the absolute cost level is discussed in items 8 and 9.
8. **There is a lower bound on cost that falls as resolution improves.** For every coordinator and behavior, the scatter shows a lower envelope: at low resolution (small $\mathrm{std}(\tau)/\varepsilon$), no scenario reaches a low cost. The separation constraints force delays that no schedule can avoid, and the 5th percentile is 2–5. As resolution grows, the envelope drops to about 0.7. Under attack, the robust coordinators keep this floor lower than the non-robust one, most clearly in the lowest-resolution quartile (2.88 vs. 5.02).
9. **Higher surveillance resolution lowers cost overall.** Cost falls steadily with $\mathrm{std}(\tau)/\varepsilon$ in all four behaviors and for all four coordinators: the median drops by a factor of about 3 from the lowest to the highest resolution quartile (e.g. malicious, `Oracle`: 10.32 → 3.21; honest, `Non-robust`: 7.55 → 2.97). Better surveillance and robust coordination are complementary: higher resolution lowers the cost level and the floor, and robustness further cuts the damage of an attack at any resolution.
10. **The conclusions hold with exact surveillance** (`exactBoxplot`). Adding surveillance error makes the trade-off sharper: under honest reporting the oracle is worse than non-robust in 997 of 1000 trials, against 573 with exact surveillance.
11. **Optimizing the order makes robustness complete and sharpens the trade-off** (Section 4.8).
    - With the order optimized, a distrusted vehicle can no longer move itself in the queue by misreporting.
    - Under `Oracle` the reports of $\mathcal M$ then have no effect at all: the cost is the same under all four behaviors in every trial (6.11 on average), and self-interested vehicles never lie.
    - The gain under attack grows (mean ratio 0.84 → 0.75; worst case over behaviors −25% instead of −14%).
    - The price under truthful reporting also grows (1.06 → 1.11 for `Oracle`): a truthful report from $\mathcal M$ no longer helps to order that vehicle, which is now placed by the noisy surveillance alone.
    - With soft trust (`Imprecise-0.3`), the saving under attack is still about 6 times the loss under truthful reporting.

## 6. Limitations and open items

- **Detection and the robust rule are confounded.** The robust coordinators also run the detection check and the non-robust one does not, so the gains in Section 4 combine both. The run with radar screening for every coordinator (`detectNonRobust = true`) exists (`monteCarloScenarioNoisyNRscreenResults.mat`, figures in `nrWithRadar/`) but is not yet summarized in this file. The optimized-order variant (Section 4.8) has only been run without screening for non-robust.
- **Detection-unaware liars.** Liars know $\tilde\tau$ (and therefore $\xi$) but choose $\delta$ without anticipating detection. A detection-aware attacker would be stronger.
- **Robust placement, not robust ordering (main rule only).** In the main rule the order comes from the accepted reports, so an accepted misreport can still move a vehicle ahead in the queue. The optimized-order variant (Section 4.8) removes this.
- **Approximate attacker.** The malicious $\delta$ comes from a grid search refined by `fmincon`, so the reported malicious costs are a lower bound on the true worst case.
- **99% guarantee.** The rule hedges a band that the Gaussian error leaves 1% of the time.
- **Myopic, not equilibrium.** Self-interested behavior is a myopic best response, not a Nash equilibrium. Best-response dynamics did not converge in about 10% of scenarios, which suggests that no pure-strategy equilibrium exists there (`selfInterestedNash.m`, `selfInterestedLearning.m`).
- **Earlier $\varepsilon$-allocation experiment** (`epsAlloc*`). It chooses $\varepsilon$ after the reports arrive, while the attacker's bound stays fixed. This is inconsistent with the story that vehicles know $\varepsilon$ before they report. Treat it as exploratory. An allocation made before the reports, $\min_\varepsilon \max_\delta J(S_\varepsilon(\hat\tau(\delta)))$, is future work.

## 7. Reproducing

```matlab
% from matlab/
runMonteCarloScenarioNoisy   % main run, ~7 min; writes monteCarloScenarioNoisyResults.mat
plotPaperFigures             % redraws every figure in for_paper/ in paper style (seconds)

% optimized-order variant (~17 min); writes monteCarloScenarioNoisyOrderOptResults.mat
orderMode = 'optimal'; runMonteCarloScenarioNoisy
jobFilter = 'OrderOpt'; plotPaperFigures                  % only the OrderOpt figures
trial = 553; robIdx = 2; resultsFile = 'monteCarloScenarioNoisyOrderOptResults.mat'; makeEdgeCaseTimeline   % robIdx 2 = Imprecise-0.3
```

`nTrials` can be set before `runMonteCarloScenarioNoisy` for a shorter run; trial $k$ uses the same draws for any `nTrials` $\ge k$.

The run script also writes old-style figures. Always run `plotPaperFigures` afterwards.
