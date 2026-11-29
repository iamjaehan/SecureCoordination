# Formulation of the main experiment

This file specifies the Monte Carlo experiment behind `matlab/for_paper/nrWithoutRadar/noisyBoxplot` and `noisyScatter` (the same figures with radar screening for every coordinator, `detectNonRobust = true`, are in `matlab/for_paper/nrWithRadar/`) precisely enough to reimplement it from scratch. The reference implementation is `matlab/runMonteCarloScenarioNoisy.m`; the figures are redrawn from its saved results by `matlab/plotPaperFigures.m`.

A variant in which the landing order is optimized as well, with the separation imposed between all pairs, is specified in Section 2.5b; its figures are in `matlab/for_paper/nrWithoutRadarOrderOpt/`. Everything else (scenarios, surveillance, detection, behaviors, coordinators, random streams) is identical.

## 1. Notation

| Symbol | Meaning |
|---|---|
| $N$ | number of vehicles ($N = 5$) |
| $\tau_i$ | true arrival time of vehicle $i$ (unknown to the coordinator) |
| $\hat\tau_i = \tau_i + \delta_i$ | reported arrival time; $\delta_i$ is the misreport |
| $\tilde\tau_i = \tau_i + \xi_i$ | surveillance estimate; $\xi_i$ is the surveillance error |
| $\varepsilon$ | surveillance resolution, common to all vehicles in a trial |
| $\mathcal M$ | vehicles able to misreport ($\mathcal M = \{2, 4\}$); all others always report truthfully |
| $\lambda_i \in [0,1]$ | coordinator's trust in vehicle $i$'s report |
| $a_i$ | assigned (commanded) landing time; vehicles land exactly at $a_i$ |
| $s_{\min}$ | minimum separation between consecutive landings ($s_{\min} = 2$) |

Two different perturbations appear and must not share a symbol: $\delta$ is the vehicle's lie and $\xi$ is the surveillance error.

## 2. One trial, in order

### 2.1 Scenario

$$
\tau_i \sim \mathcal U(0, 10) \ \text{i.i.d.}, \qquad
\varepsilon \sim \mathcal U(0.25, 1.25), \qquad \varepsilon_i = \varepsilon \ \forall i .
$$

$\tau$ is **not** sorted, so vehicle identity is the draw index and $\mathcal M = \{2,4\}$ means the 2nd and 4th draws.

### 2.2 Surveillance

$$
\tilde\tau_i = \tau_i + \xi_i, \qquad \xi_i \sim \mathcal N\!\left(0, \sigma^2\right), \quad \sigma = \varepsilon / 2.5758 ,
$$

so $[\tilde\tau_i - \varepsilon, \tilde\tau_i + \varepsilon]$ contains $\tau_i$ with probability 0.99.

### 2.3 Reports

$\delta_i = 0$ for $i \notin \mathcal M$. For $i \in \mathcal M$, $|\delta_i| \le \varepsilon$, and the misreport is chosen by one of four behaviors (Section 3). Liars know $\tau$, $\tilde\tau$, $\varepsilon$, $\lambda$ and the coordination rule, but choose $\delta$ **without accounting for the detection check** of Section 2.4.

### 2.4 Detection and exception handling

Applied by every coordinator that uses surveillance, i.e. every coordinator with some $\lambda_i < 1$. It is not applied by the non-robust coordinator, which is the nominal problem and uses no surveillance.

$$
\mathcal F = \{\, i : |\hat\tau_i - \tilde\tau_i| > \varepsilon \,\}, \qquad
i \in \mathcal F \;\Rightarrow\; \hat\tau_i \leftarrow \tilde\tau_i, \ \ \lambda_i \leftarrow 0 .
$$

A flagged report is switched off, and the vehicle is ordered and scheduled on surveillance alone. Truthful reports are flagged only when $|\xi_i| > \varepsilon$, which is the 1% false-alarm rate. A lie with $|\delta_i| \le \varepsilon$ can still be flagged when $|\delta_i - \xi_i| > \varepsilon$.

### 2.5 Coordination rule $a = S_\lambda(\hat\tau, \tilde\tau)$

**Landing order.** $\pi$ sorts the (possibly replaced) reports in ascending order: $\hat\tau_{\pi(1)} \le \dots \le \hat\tau_{\pi(N)}$.

**Schedule** (paper Eq. 10/18, with the inner max solved in closed form):

$$
a = \arg\min_{a}\ \sum_{i=1}^{N} \Big[ \lambda_i (a_i - \hat\tau_i)^2 + (1-\lambda_i)\, \max_{|\xi| \le \varepsilon} (a_i - \tilde\tau_i - \xi)^2 \Big]
\quad \text{s.t.} \quad a_{\pi(k+1)} - a_{\pi(k)} \ge s_{\min}, \ k = 1,\dots,N-1,
$$

$$
\max_{|\xi| \le \varepsilon} (a_i - \tilde\tau_i - \xi)^2 = \big(|a_i - \tilde\tau_i| + \varepsilon\big)^2 .
$$

The separation constraint is imposed only between consecutive vehicles in the order $\pi$, not between all pairs. As a convex QP in $x = (a, t)$ with epigraph variables $t_i \ge |a_i - \tilde\tau_i|$:

$$
\min_{a,\,t}\ \sum_i \Big[ \lambda_i (a_i - \hat\tau_i)^2 + (1-\lambda_i)(t_i + \varepsilon)^2 \Big]
\quad \text{s.t.} \quad t_i \ge a_i - \tilde\tau_i,\ \ t_i \ge \tilde\tau_i - a_i,\ \ t_i \ge 0,\ \ a_{\pi(k+1)} - a_{\pi(k)} \ge s_{\min}.
$$

The code solves this with `quadprog` in the sorted order and maps the result back to the original indices.

### 2.5b Variant: optimized landing order (`orderMode = 'optimal'`)

The order is no longer taken from the reports. The same objective is minimized with the separation imposed between **all pairs**:

$$
a = \arg\min_{a}\ \sum_{i=1}^{N} \Big[ \lambda_i (a_i - \hat\tau_i)^2 + (1-\lambda_i)\big(|a_i - \tilde\tau_i| + \varepsilon\big)^2 \Big]
\quad \text{s.t.} \quad |a_i - a_j| \ge s_{\min}\ \ \forall i \ne j .
$$

The feasible set is a union of $N!$ convex sets, one per order $\pi$, so the problem is solved exactly as the minimum over orders of the fixed-order QP of Section 2.5. Detection (Section 2.4) is applied before, as in the main rule.

**Exact pruning of orders.** Each vehicle's cost can be written as

$$
(a_i - c_i)^2 + 2 w_i |a_i - \tilde\tau_i| + \text{const}, \qquad
c_i = \lambda_i \hat\tau_i + (1-\lambda_i)\tilde\tau_i, \quad w_i = (1-\lambda_i)\varepsilon .
$$

Suppose $i$ lands before $j$ ($a_i < a_j$) and $c_i - c_j > w_i + w_j$. Swapping their two landing times keeps every pairwise separation. The quadratic parts change by $2(a_j - a_i)(c_j - c_i)$ and the absolute-value parts by at most $2(w_i + w_j)(a_j - a_i)$, so the total change is negative. Such an order is never optimal, so $j$ must precede $i$. Only orders consistent with these forced precedences are solved; the minimum is unchanged.

Consequences:
- For `Non-robust` ($\lambda = 1$, all $w_i = 0$) the only remaining order is the one sorted by $\hat\tau$, so this coordinator is identical to the main rule.
- For `Oracle`, vehicles in $\mathcal M$ ($\lambda_i = 0$) are placed by $\tilde\tau_i$ in both position and order, so their reports have no effect on the schedule.
- On the experiment's scenarios, 2.4 (`Oracle`), 2.9 (`Imprecise-0.3`) and 3.3 (`Imprecise-0.6`) orders remain on average, out of 120. The pruned and full enumerations were checked to give the same optimum on 2000 random instances with arbitrary $\lambda \in [0,1]$.

Ties between orders keep the order sorted by $c$.

### 2.6 Evaluation (always against the true $\tau$)

$$
J_{\text{sys}} = \sum_{i=1}^{N} (a_i - \tau_i)^2, \qquad
J_{\mathcal M} = \frac{1}{|\mathcal M|} \sum_{i \in \mathcal M} (a_i - \tau_i)^2 .
$$

## 3. Behaviors of the vehicles in $\mathcal M$

Here $a(\delta)$ denotes the schedule of Section 2.5, or of Section 2.5b in the variant (including the detection step of Section 2.4 only where noted) when $\hat\tau_{\mathcal M} = \tau_{\mathcal M} + \delta$.

| Behavior | Definition |
|---|---|
| Malicious | $\delta = \arg\max_{\|\delta_i\| \le \varepsilon,\, i \in \mathcal M}\ \sum_j \big(a_j(\delta) - \tau_j\big)^2$, the system-cost-maximizing joint lie |
| Self-interested | myopic best response: $\delta_i = \arg\min_{\|d\| \le \varepsilon} \big(a_i(d, \delta_{-i} = 0) - \tau_i\big)^2$ for each $i \in \mathcal M$, chosen independently (each vehicle assumes the others are truthful), then reported simultaneously |
| Random | $\delta_i \sim \mathcal U(-\varepsilon, \varepsilon)$ i.i.d. |
| Honest | $\delta_i = 0$ |

In both optimizations, $a(\cdot)$ is the schedule **without** the detection step (the liars ignore detection); detection is applied afterwards to the chosen $\delta$.

**Numerical solution.**
- **Malicious:** grid search over $[-\varepsilon, \varepsilon]^{|\mathcal M|}$ with 15 points per axis, then `fmincon` from the best grid point within the box. The objective is piecewise quadratic in $\delta$, with kinks where the order $\pi$ changes; the result is an approximate worst case.
- **Self-interested:** for each $i$, a grid search over 15 points of $[-\varepsilon, \varepsilon]$, evaluated in order of increasing $|d|$ so that ties go to the smallest lie (a vehicle with nothing to gain stays truthful), then `fminbnd` within one grid cell of the best point.

The malicious $\delta$ and the self-interested $\delta$ are recomputed for each trial and each coordinator, since both depend on $\lambda$.

## 4. Coordinators

| Name | $\lambda$ (vehicles 1–5) | $\|\lambda - \lambda_{\text{oracle}}\|_2$ |
|---|---|---|
| `Oracle` | $[1, 0, 1, 0, 1]$ | 0.00 |
| `Imprecise-0.3` | $[0.7, 0.3, 0.7, 0.3, 0.7]$ | 0.67 |
| `Imprecise-0.6` | $[0.4, 0.6, 0.4, 0.6, 0.4]$ | 1.34 |
| `Non-robust` | $[1, 1, 1, 1, 1]$ | 1.41 |

`Oracle` means that the coordinator knows which vehicles can misreport, not that its cost is minimal. In `Imprecise-0.6`, the trust ordering is inverted: the truthful vehicles are distrusted more than $\mathcal M$.

## 5. Monte Carlo protocol and reported quantities

- 1000 trials. Every coordinator and every behavior sees the same $\tau$, $\varepsilon$, $\xi$ and random $\delta$ within a trial, so all comparisons are paired.
- Random streams:
  - The main stream (`rng(42)`) draws, per trial, $\tau$ (5 values), then $\varepsilon$, then the random-behavior $\delta$ (2 values).
  - $\xi$ comes from a separate stream (`mt19937ar`, seed 2026) as an $N \times 1000$ standard-normal matrix scaled by $\sigma$.
  - With this setup, trial $k$ has the same scenario as trial $k$ of the noise-free run (`runMonteCarloScenario.m`).
- Normalized system cost (box plot): $J_{\text{sys}}(\text{coordinator}) / J_{\text{sys}}(\texttt{Non-robust})$ for the same trial and behavior (`st.baseIdx = 4` in `plotPaperFigures.m`). Trials with baseline cost $\le 10^{-6}$ are dropped (none occurred).
- Scatter plot: $J_{\text{sys}}$ against $\mathrm{std}(\tau)/\varepsilon$, using MATLAB's `std`, which normalizes by $N-1$.
- Also recorded: $J_{\mathcal M}$, the number of lies flagged, and the number of truthful reports flagged.

## 6. Modeling assumptions to state in the paper

1. **99% guarantee.** The rule hedges against $|\tau_i - \tilde\tau_i| \le \varepsilon$, while the Gaussian error leaves this interval with probability 0.01.
2. **Detection-unaware liars.** Liars use $\tilde\tau$ to evaluate outcomes but do not avoid detection. A detection-aware liar would be stronger.
3. **Order from reports (main rule only).** In the main rule the landing order comes from the (accepted) reports. The robust rule limits where a vehicle is placed within its slot, but an accepted misreport can still change the order. The variant of Section 2.5b removes this by optimizing the order as well.
4. **Symmetric cost.** $(a_i - \tau_i)^2$ penalizes early and late assignment equally.
5. **Full compliance.** Vehicles land exactly at the assigned $a_i$.

## 7. Parameters

| Parameter | Value |
|---|---|
| $N$ | 5 |
| $\mathcal M$ | $\{2, 4\}$ |
| $s_{\min}$ | 2 |
| $\tau_i$ | $\mathcal U(0, 10)$ |
| $\varepsilon$ | $\mathcal U(0.25, 1.25)$ |
| $\sigma$ | $\varepsilon / 2.5758$ |
| Trials | 1000 |
| Grid points per axis (malicious, self-interested) | 15 |
| Detection threshold | $\varepsilon$ |

## 8. Code map

| Piece | File |
|---|---|
| Experiment driver | `matlab/runMonteCarloScenarioNoisy.m` (`orderMode = 'sorted'` or `'optimal'`) |
| Rule $S_\lambda$: ordering + QP | `matlab/reorderedSchedule.m`, `matlab/solveSchedule.m` |
| Optimized order (Section 2.5b) | `matlab/optimalOrderSchedule.m` |
| Malicious search | `matlab/worstCaseOrderedDeltaNoisy.m` |
| Self-interested (myopic) | `matlab/selfInterestedMyopic.m` |
| $J_{\text{sys}}$ | `matlab/trueCost.m` |
| Paper figures | `matlab/plotPaperFigures.m` → `matlab/for_paper/` |
| Saved results | `matlab/monteCarloScenarioNoisyResults.mat`; variant: `matlab/monteCarloScenarioNoisyOrderOptResults.mat` |

Not used by this experiment but kept for reference: `matlab/selfInterestedNash.m` (sequential best-response dynamics) and `matlab/selfInterestedLearning.m` (damped learning rule). In a 50-scenario check, both reached the same equilibria whenever best-response dynamics converged, and neither converged in the remaining roughly 10% of scenarios.
