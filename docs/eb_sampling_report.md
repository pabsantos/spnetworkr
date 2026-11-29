# Sampled edge betweenness: accuracy vs. run time

## Goal

Exact edge betweenness on the full São Paulo drivable network (122,531 nodes,
304,028 edges, directed multigraph) takes about 17 minutes. This benchmark
checks how closely a sampled estimate matches the exact values, and how much
time it saves.

## Method

- **Estimator:** Brandes & Pich (2007) pivot sampling. Shortest paths are
  counted only from `k = round(frac * n)` random source vertices, then scaled
  by `n / k` and normalized by `n(n - 1)`, the same normalization as the exact
  calculation (`calc_sampled_edge_betweenness()` in `R/sample_betweenness.R`).
- **Sample fractions:** 1%, 5%, 10%, 25%, 50%, 75% and 90%, with 10
  repetitions each. The exact calculation is the 100% point.
- **Metrics against the exact values:** Spearman rank correlation, RMSE, MAE,
  and elapsed time in seconds.

## Results

Means over the 10 repetitions:

| Fraction | Spearman | RMSE     | MAE      | Time (s) |
|---------:|---------:|---------:|---------:|---------:|
| 1%       | 0.745    | 3.23e-04 | 7.07e-05 | 10       |
| 5%       | 0.828    | 1.42e-04 | 3.58e-05 | 49       |
| 10%      | 0.869    | 9.08e-05 | 2.51e-05 | 98       |
| 25%      | 0.924    | 5.73e-05 | 1.53e-05 | 250      |
| 50%      | 0.963    | 3.21e-05 | 8.85e-06 | 492      |
| 75%      | 0.984    | 1.79e-05 | 5.01e-06 | 729      |
| 90%      | 0.993    | 1.05e-05 | 2.81e-06 | 888      |
| 100%     | 1        | 0        | 0        | 1,028    |

![Sampled edge betweenness benchmark](../plots/sp_graph_eb_sampling.png)

## Findings

- **Run time is linear in the sample fraction.** At about 10 s per 1% of
  sources, sampling saves time in direct proportion to the fraction left out.
- **Accuracy has diminishing returns.** Spearman goes from 0.745 to 0.869
  between 1% and 10%. Getting from there to 0.96 takes another 40 percentage
  points of sources.
- **Results are stable across repetitions.** The standard deviation of
  Spearman is at most 0.002 at every fraction, so one run per fraction is
  representative.
- **Trade-off:** 25% (Spearman 0.92, about 4 min) and 50% (0.96, about 8 min)
  are reasonable middle points. A rank correlation of 0.87 at 10% may not be
  enough for analyses that depend on the ordering of individual edges.
