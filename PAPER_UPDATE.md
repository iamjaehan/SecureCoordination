# 논문 업데이트 노트: 순서 최적화 + screening을 아는 공격자

현재 원고(_Spoofing Resilient Coordination_)의 실험 설정에서 바뀐 점과, 원고에 들어갈 새 수치를 정리한 문서입니다.
모든 새 수치는 `matlab/monteCarloScenarioNoisyOrderOptScreenAwareResults.mat`(1000 trial)에서 계산했습니다.
그림은 모두 `matlab/for_paper/orderOptScreenAware/`에 있습니다.

---

## 1. 실험 설정에서 바뀐 점

| 항목 | 현재 원고 | 새 실험 |
|---|---|---|
| 착륙 순서 | 보고값(screening 후)을 정렬해서 고정 (Eq. 6) | **순서도 최적화 대상.** 간격 제약을 모든 pair에 적용: \|a_i − a_j\| ≥ d_min, ∀ i ≠ j |
| 공격자의 screening 인식 | τ̃를 알지만 screening을 고려하지 않고 δ를 고름 (걸릴 수 있음) | **screening 구간 안에서만 거짓말.** δ_i ∈ [ξ_i − ε, ξ_i + ε] ∩ [−ε, ε] |
| screening 인식 적용 대상 | — | malicious, self-interested만. random, honest는 그대로 |
| non-robust를 상대할 때 | \|δ_i\| ≤ ε | 그대로 (non-robust는 screening을 하지 않음) |

다음은 바뀌지 않았습니다: 시나리오 분포, 레이더 오차 모델(Eq. 14), M = {2, 4}, coordinator 4종(Table 1), screening 규칙(Remark 1), 평가 지표, 1000 trial, 난수 시드.

### 결과적으로 달라진 점 (요약)

- **robust 쪽 이득이 커졌습니다.** 공격 시 평균 비용 감소폭이 15–16%에서 **19–26%**로 늘었습니다.
- **정직할 때 치르는 비용도 커졌습니다.** 3–6%에서 **5–11%**가 됐습니다.
- **`Full confidence`는 거짓말에 완전히 면역입니다.** 네 behavior 모두에서 trial마다 비용이 똑같습니다.
  - 2, 4번(λ = 0)은 순서와 배치 모두 τ̃로 정해지므로 보고값이 아무 영향을 주지 않습니다.
  - self-interested 거짓 보고도 사실상 사라집니다(2000건 중 21건, §4.6 참고).
- **screening은 더 이상 거짓말을 잡지 못합니다**(전략적 거짓말 중 걸린 것 0건). 그래서 robust 쪽 이득은 screening이 아니라 robust 규칙에서 나옵니다. 원고 결론의 future work("screening 효과와 robust 최적화 효과의 분리")에 일부 답이 됩니다.

---

## 2. 정식화 변경 (Section IV)

### 2.1 새 robust sequencing 문제 (Eq. 11, 13 대체)

$$
\min_{a}\ \max_{\eta_i \in \mathcal U_i}\ \sum_{i=1}^{N} \Big[(1-\lambda_i) J_i(a_i, \tilde\tau_i - \eta_i) + \lambda_i J_i(a_i, \hat\tau_i)\Big]
\quad \text{s.t.}\quad |a_i - a_j| \ge d_{\min},\ \ \forall i \ne j .
$$

- 내부 max는 기존과 같은 닫힌 해(Eq. 12)를 가집니다.
- 모든 pair 제약은 볼록이 아닙니다. 하지만 순서 π마다 기존 볼록 QP(Eq. 13)를 풀고 그중 최솟값을 고르면 정확히 풀립니다.
- 원고에서 "The coordinator determines the landing order π by sorting the reported arrival times after the screening process" 문장은 삭제해야 합니다.

### 2.2 순서 pruning (Proposition으로 넣을 것을 제안)

vehicle i의 비용은 다음처럼 쓸 수 있습니다.

$$
(a_i - c_i)^2 + 2 w_i |a_i - \tilde\tau_i| + \text{const},\qquad
c_i = \lambda_i \hat\tau_i + (1-\lambda_i)\tilde\tau_i,\quad w_i = (1-\lambda_i)\varepsilon_i .
$$

**명제.** c_i − c_j > w_i + w_j 이면, 어떤 최적해에서도 j가 i보다 먼저 착륙합니다.

**증명 스케치(exchange argument).**
1. i가 j보다 먼저(a_i < a_j)라고 하고, 두 착륙 시각을 맞바꿉니다.
2. 착륙 시각의 집합이 그대로이니 모든 pair 간격 조건은 계속 만족합니다.
3. 이차항의 변화는 2(a_j − a_i)(c_j − c_i)입니다.
4. 절댓값 항의 변화는 2(w_i + w_j)(a_j − a_i)보다 작거나 같습니다.
5. 따라서 전체 변화는 음수이고, 원래 해는 최적이 아닙니다.

**따름 결과**
- λ = 1(non-robust)이면 모든 w_i = 0이므로 최적 순서는 τ̂ 정렬 순서와 같습니다. 즉 **nominal 문제(Eq. 7)는 그대로 유지됩니다.** Eq. 13 아래의 "reduces to (7)" 문장도 그대로 성립합니다.
- 실험에서 120개 순서 중 평균 2.4–3.3개만 풀면 됩니다. 2000개 무작위 사례에서 120개 전체를 푼 결과와 일치하는 것도 확인했습니다.

### 2.3 Section V.B 공격자 가정 문장

현재 문장: "…exact knowledge of τ, τ̃, ε, λ, and the coordination rule, including the report screening mechanism."

- 구현과 맞추려면 **"and choose deviations that pass the screening check, i.e., |τ̂_i − τ̃_i| ≤ ε"**를 덧붙이면 됩니다.
- Eq. 15, 16의 제약 |δ_i| ≤ ε은 screening을 하는 coordinator를 상대할 때 **|δ_i| ≤ ε and |τ_i + δ_i − τ̃_i| ≤ ε**가 됩니다.
- 예외: |ξ_i| > ε인 trial(약 1%)에서는 정직한 보고(δ = 0)가 이 구간 밖에 있습니다. 이때 self-interested vehicle은 구간 안에서 0에 가장 가까운 값을 보고합니다.

---

## 3. 섹션별 수정 목록 (현재 원고 → 새 값)

| 위치 | 현재 원고 | 새 값 / 수정 |
|---|---|---|
| Abstract | 공격 시 15–16% 감소, 정직할 때 3–6% 증가 | **19–26% 감소**, **5–11% 증가** |
| Nomenclature | π = landing order; d_min "between consecutive arrivals" | π는 최적화 변수가 됨; d_min "between any two arrivals" |
| III (Eq. 6, 7) | — | 그대로. 2.2절 따름 결과를 한 문장으로 언급 |
| IV.C (Eq. 11, 13) | 정렬로 정한 π에 대해서만 제약 | 2.1절, 2.2절로 교체 |
| V.B | screening 포함 지식 | 2.3절 문장으로 수정 |
| V.E.1 본문 | 공격 시 15–16%; self-int/random은 2% 이내 차이; 정직할 때 6% / 3% | 공격 시 **19–26%**; self-int에서는 robust가 **3–5% 더 좋음**, random은 2% 이내; 정직할 때 **11%**(Full conf.) / **5–6%**(imprecise) |
| V.D.1 (Eq. 18) | 정규화 비용 J_sys / J_sys^NR | 리뷰어 피드백에 따라 **paired 차이** ΔJ_sys = J_sys(a, τ) − J_sys(a^NR, τ)로 정의 변경. 본문의 퍼센트는 평균의 비율로 그대로 보고 가능 |
| Fig. 3 | `nrWithoutRadar/noisyBoxplot` (비율, 로그 축) | `orderOptScreenAware/noisyDiffBoxplot` (paired 차이, 선형 축, 밀도 jitter) |
| Table 2 | §4.2의 옛 값 | §4.2의 새 값 |
| V.E.2 본문 | CVaR: 공격 시 9–10% 감소, 정직할 때 1–2% 증가, 이득/비용 7–10× vs 평균 4–7× | CVaR: 공격 시 **15–20% 감소**, 정직할 때 **2–9% 증가**. "tail에서 비대칭이 커진다"는 서술은 **Imprecise-0.6에만 해당**(§5.2) |
| Fig. 4, V.E.3 | Gini 평균 0.50–0.54 | **0.50–0.53**. "공격 시 robust 쪽 Gini가 약간 높다"는 서술은 그대로 성립 |
| Fig. 5, V.E.4 | — | 그림만 교체. 경향(해상도가 높을수록 비용 감소, 하한선)은 그대로 |
| VI.A | p* ≈ 20%, 13%, 12% | **23%, 14%, 16%** |
| VI.B | Imprecise-0.6도 Full confidence와 비슷 | 약하게 수정 필요(§5.3) |
| VI.D | Gini 4–6% 증가, 비용 15–16% 감소 | Gini **4.5–6.7% 증가**, 비용 **19–26% 감소** |
| VII | 15–16%, 3–6%; future work에 "robust landing-order selection"과 "screening/robust 효과 분리" | 수치 교체. 두 future work 항목은 이번에 다뤘으므로 삭제 또는 수정 |

---

## 4. 새 실험값 (전체)

coordinator는 Full confidence / Imprecise-0.3 / Imprecise-0.6 / Non-robust 순서입니다.

### 4.1 평균 시스템 비용

| | Malicious | Self-interested | Random | Honest |
|---|---|---|---|---|
| Full confidence | 6.11 | 6.11 | 6.11 | 6.11 |
| Imprecise-0.3 | 6.08 | 5.95 | 5.92 | 5.85 |
| Imprecise-0.6 | 6.60 | 5.97 | 5.99 | 5.80 |
| Non-robust | 8.18 | 6.29 | 5.99 | 5.50 |

**Non-robust 대비 평균 비용 비율** (Fig. 3의 ◇)

| | Malicious | Self-interested | Random | Honest |
|---|---|---|---|---|
| Full confidence | 0.747 (−25.3%) | 0.972 (−2.8%) | 1.020 (+2.0%) | 1.110 (+11.0%) |
| Imprecise-0.3 | 0.743 (−25.7%) | 0.946 (−5.4%) | 0.988 (−1.2%) | 1.062 (+6.2%) |
| Imprecise-0.6 | 0.807 (−19.3%) | 0.949 (−5.1%) | 1.001 (+0.1%) | 1.054 (+5.4%) |

**trial별 비율의 중앙값** (Fig. 3의 빨간 선)

| | Malicious | Self-interested | Random | Honest |
|---|---|---|---|---|
| Full confidence | 0.779 | 1.002 | 1.005 | 1.058 |
| Imprecise-0.3 | 0.787 | 1.000 | 1.000 | 1.025 |
| Imprecise-0.6 | 0.884 | 0.998 | 1.001 | 1.023 |

### 4.2 Table 2 (새 값)

괄호 안은 Non-robust 대비 절대 차이입니다.

| Coordinator | Mean, Malicious | Mean, Honest | CVaR₀.₉₅, Malicious | CVaR₀.₉₅, Honest |
|---|---|---|---|---|
| Full confidence | 6.11 (−2.07) | 6.11 (+0.61) | 20.67 (−4.94) | 20.67 (+1.66) |
| Imprecise-0.3 | 6.08 (−2.11) | 5.85 (+0.34) | 20.48 (−5.14) | 19.85 (+0.83) |
| Imprecise-0.6 | 6.60 (−1.58) | 5.80 (+0.30) | 21.82 (−3.80) | 19.43 (+0.42) |
| Non-robust | 8.18 | 5.50 | 25.62 | 19.02 |

참고로 현재 원고 Table 2에는 반올림 차이가 두 군데 있습니다. Imprecise-0.3의 malicious 평균은 6.98이 아니라 6.99이고, Full confidence의 honest 차이는 +0.32가 아니라 +0.31입니다.

### 4.3 이득 대비 비용, p* (V.E.2, VI.A)

| | Full confidence | Imprecise-0.3 | Imprecise-0.6 |
|---|---|---|---|
| CVaR₀.₉₅ 변화, malicious | −19.3% | −20.1% | −14.8% |
| CVaR₀.₉₅ 변화, honest | +8.7% | +4.4% | +2.2% |
| 이득/비용, CVaR 기준 | 3.0× | 6.2× | 9.1× |
| 이득/비용, 평균 기준 | 3.4× | 6.2× | 5.3× |
| **p\*** (= ΔJ_hon / (ΔJ_mal + ΔJ_hon)) | **22.6%** | **13.9%** | **15.9%** |

### 4.4 behavior를 모를 때의 최악 비용 (trial마다 네 behavior 중 최대)

| | 평균 | CVaR₀.₉₅ |
|---|---|---|
| Full confidence | 6.11 (−25%) | 20.67 |
| Imprecise-0.3 | 6.09 (−26%) | 20.48 |
| Imprecise-0.6 | 6.62 (−19%) | 21.97 |
| Non-robust | 8.18 | 25.62 |

### 4.5 Gini (Fig. 4)

| | Malicious | Self-interested | Random | Honest |
|---|---|---|---|---|
| Full confidence | 0.529 | 0.529 | 0.529 | 0.529 |
| Imprecise-0.3 | 0.519 | 0.518 | 0.508 | 0.508 |
| Imprecise-0.6 | 0.528 | 0.516 | 0.509 | 0.505 |
| Non-robust | 0.496 | 0.528 | 0.502 | 0.498 |

공격 시 Non-robust 대비 Gini 증가폭: +6.7% / +4.5% / +6.5%

### 4.6 거짓 보고와 screening

기회는 2000번(2 vehicle × 1000 trial)입니다.

| | Self-interested 거짓 보고 수 | 걸린 비율: Malicious / Self-int. | 걸린 비율: Random | 정직한 보고의 오탐 |
|---|---|---|---|---|
| Full confidence | 21 | 0% / 0% | 16.1% | 1.0% |
| Imprecise-0.3 | 1908 | 0% / 0% | 16.1% | 1.0% |
| Imprecise-0.6 | 1997 | 0% / 0% | 16.1% | 1.0% |
| Non-robust | 1789 | — | — | — |

- Full confidence의 21건은 \|ξ_i\| > ε라서 정직한 보고가 screening 구간 밖에 있는 경우입니다. 이때는 구간 안의 값을 보고할 수밖에 없습니다(§2.3).

**trial 단위 비교**
- 공격 시 robust가 Non-robust보다 나은 trial: 921 / 962 / 886개
- 정직할 때 robust가 더 나쁜 trial: 999 / 998 / 999개

---

## 5. 해석에서 달라지는 점

### 5.1 Full confidence의 면역성 (새 논점)

- λ = 0인 vehicle은 순서까지 τ̃로 정해지므로, 보고값이 스케줄에 전혀 영향을 주지 않습니다.
- 그래서 비용이 behavior와 무관하게 같고(6.11), self-interested vehicle은 거짓말할 이유가 없습니다.
- 대가는 정직할 때 가장 큰 비용 증가(+11%)입니다. 정직한 보고에 담긴 순서 정보까지 버리기 때문입니다.
- VI.B 마지막 문단("perfect knowledge가 항상 좋은 건 아니다")을 더 강하게 뒷받침합니다.

### 5.2 tail에서의 비대칭 (V.E.2 서술 수정 필요)

- 현재 원고: "CVaR 기준 이득/비용 7–10배 > 평균 기준 4–7배이므로, tail에서 비대칭이 커진다."
- 새 결과에서는 Imprecise-0.6만 그렇고(9.1× > 5.3×), Full confidence는 오히려 반대(3.0× < 3.4×)입니다.
- 대신 쓸 수 있는 메시지: **tail에서 이득의 절대 크기가 크게 늘었다**(CVaR 감소폭 2.2–2.5 → 3.8–5.1).

### 5.3 λ 민감도 (VI.B 수정 필요)

- 공격 시 Imprecise-0.6은 −19.3%로, 다른 두 coordinator(−25%대)보다 눈에 띄게 덜 좋습니다.
- Imprecise-0.6은 M을 더 믿는 설정이라, screening으로 거짓말을 잡아내던 효과에 더 많이 기대고 있었습니다. 공격자가 screening을 피하자 그 효과가 사라진 것입니다.
- "imprecise λ로도 이득이 유지된다"는 결론은 그대로 유지됩니다. 하지만 "comparable performance" 표현은 "still substantial but reduced" 정도로 약하게 고쳐야 합니다.

### 5.4 screening 효과와 robust 효과의 분리 (VII future work 관련)

- 전략적 거짓말이 하나도 걸리지 않는데도 robust 쪽 이득은 오히려 커졌습니다.
- 따라서 이득의 대부분은 robust 최적화(순서 최적화 포함)에서 나옵니다.

---

## 6. 그림

| 원고 | 새 파일 (`matlab/for_paper/orderOptScreenAware/`) | 캡션 메모 |
|---|---|---|
| Fig. 1, 2 | (개념도, 변경 없음) | Fig. 2는 screening을 아는 공격자 설명에 그대로 활용 가능 |
| Fig. 3 | `noisyDiffBoxplot.pdf` | 아래 캡션 초안 참고. 비율 버전 `noisyBoxplot.pdf`는 appendix용으로 남겨 둠 |
| Fig. 4 | `noisyGini.pdf` | 기존 캡션 그대로 사용 가능. 점은 밀도 jitter(violin 모양) |
| Fig. 5 | `noisyScatter.pdf` | 기존 캡션 그대로 사용 가능 |
| (새 그림) edge case | `edgeCase_use.pdf` | 아래 참고 |

### Fig. 3 캡션 초안 (paired 차이)

> Paired differences in system-level sequencing cost relative to the Non-robust coordinator, $J_{\rm sys} - J_{\rm sys}^{\rm NR}$, computed for the same scenario and reporting behavior. Values below zero indicate an improvement over Non-robust coordination. The boxes represent the interquartile ranges, the red lines the medians, and the diamonds the mean differences. Each dot represents an individual scenario, spread horizontally by local density; 88 of 12,000 points lie outside the plotted range.

paired 차이를 쓰는 이유: 같은 시나리오에서 coordinator 간 비용의 상관계수가 0.92–0.99라, 시나리오 간 변동이 차이에서 상쇄됩니다. 예를 들어 Honest, Imprecise-0.3의 평균 차이 +0.34는 따로 비교한 95% CI [−0.07, +0.75]에서는 유의하지 않지만, paired 95% CI [+0.30, +0.38]에서는 뚜렷하게 유의합니다.

### Edge case: trial 362 (`edgeCase_use`)

- **조건:** ε = 0.90. 모든 vehicle의 레이더 오차가 0.43σ 이하로 작아서, screening 구간이 거짓말을 거의 막지 않습니다. robust 규칙이 스스로 막은 사례입니다.
- **그림 요소**
  - 맨 위 줄의 점선 사각형: screening 구간 τ̃_i ± ε
  - ×: 레이더 추정값 τ̃_i
  - 빗금 다이아몬드(줄 위): Non-robust를 상대한 malicious 보고
  - 빈 다이아몬드(줄 아래): Imprecise-0.3을 상대한 malicious 보고

| | 착륙 순서 | J |
|---|---|---|
| Malicious, Non-robust | 3 → 2 → 5 → 4 → 1 | 24.45 |
| Malicious, Imprecise-0.3 | 3 → 4 → 5 → 2 → 1 | 13.13 |
| Truthful, Imprecise-0.3 | 3 → 4 → 5 → 2 → 1 | 13.08 |
| Truthful, Non-robust | 3 → 4 → 5 → 1 → 2 | 12.07 |

- **Non-robust:** 거짓말하는 2번이 일찍 보고해서 두 번째 착륙 자리로 끼어들고, 4번은 늦게 보고해서 뒤로 빠집니다. **정직한 1번은 네 번째에서 맨 뒤로 밀려납니다.** 비용은 두 배가 됩니다(12.07 → 24.45).
- **Imprecise-0.3:** 공격을 받아도 순서가 바뀌지 않고, 비용 차이는 +0.05입니다.
- **주의:** Imprecise-0.3은 정직할 때도 1번을 맨 뒤에 둡니다. 이것이 정직할 때 치르는 비용 +1.0의 원인입니다. 따라서 "정직한 1번이 밀려난다"는 장면은 Non-robust에 대해서만 공격 때문이라고 써야 합니다.
- **예비 그림:** `edgeCase_t167`. 공격 효과는 더 크지만, 4번의 레이더 오차가 +2.3σ로 커서 screening과 robust 규칙이 함께 막은 사례입니다.

---

## 7. 원고에 적어둘 만한 가정과 한계

1. **근사 공격자:** malicious δ는 grid 탐색 후 `fmincon`으로 다듬은 값이라, 실제 최악의 하한입니다.
2. **myopic self-interested:** 다른 vehicle이 정직하다고 가정한 best response이고, Nash equilibrium이 아닙니다(기존과 동일).
3. **screening을 아는 공격자의 지식:** τ̃(따라서 ξ)를 정확히 안다고 가정합니다. 공격자에게 유리한 가정입니다.
4. **99% 보장:** robust 규칙은 \|ξ\| ≤ ε를 가정하지만, Gaussian 오차는 1% 확률로 이 범위를 벗어납니다(기존과 동일).

---

## 8. 재현 방법

```matlab
% matlab/ 에서
orderMode = 'optimal'; screenAware = true; runMonteCarloScenarioNoisy   % ~20분
jobFilter = 'ScreenAware'; plotPaperFigures                            % Fig. 3, 4, 5
trial = 362; robIdx = 2; outName = 'edgeCase_use'; ...
    resultsFile = 'monteCarloScenarioNoisyOrderOptScreenAwareResults.mat'; makeEdgeCaseTimeline
```

중간 단계 결과(순서 최적화만 적용, screening을 모르는 공격자)는 `monteCarloScenarioNoisyOrderOptResults.mat`와 `for_paper/orderOpt/`에 있습니다.
