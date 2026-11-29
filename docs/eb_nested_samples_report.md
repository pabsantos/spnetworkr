# Border effect: edge betweenness on nested areas

## Goal

Edge betweenness only counts shortest paths inside the network that is
analyzed, so the extent of that network can change the result: paths that
would leave the area and come back are cut, and edges near the boundary may
gain or lose importance. This analysis computes edge betweenness on five
nested areas, from the city center to the whole metropolitan region, to see
how the pattern and the distribution change with the extent of the network.

## Method

- **Samples:** five drivable networks (OSMnx, `network_type = "drive"`), each
  downloaded for a union of OD survey zones:

  | Sample | Area | OD zones |
  |---|---|---:|
  | `se` | Sé subprefecture | 29 |
  | `centro` | Expanded center (mini-anel / rodízio area) | 112 |
  | `sp` | São Paulo municipality | 343 |
  | `sp_buffer` | São Paulo + the OD zones that touch it | 402 |
  | `rmsp` | São Paulo Metropolitan Region | 527 |

  `se` and `centro` take the OD zones with at least half of their area inside
  the GeoSampa polygons (`geoportal:subprefeitura` and
  `geoportal:restricao_circulacao_veiculo_mian`, in `data-raw/`). The Sé
  selection covers 26.6 km² against the official 26.7 km². The expanded center
  covers 144.6 km² against 150.9 km².
- **Metric:** exact edge betweenness over all pairs of each network (directed
  multigraph), normalized by `n(n - 1)` (`calc_edge_betweenness()` in
  `R/calc_graph.R`). Each network is analyzed independently, so a sample's
  shortest paths cannot leave its area.
- **Network length:** one-way edges count once, and two-way streets (one edge
  per direction) count half per edge, so each street is counted once.
- **Code:** `R/eb_samples.R`. The exact calculation took 2 h 42 min for the
  five samples together.

## Results

### Network size

| Sample | Vertices | Edges | Length (km) |
|---|---:|---:|---:|
| Sé subprefecture | 2,999 | 5,737 | 458 |
| Expanded center | 16,894 | 35,271 | 2,466 |
| São Paulo | 122,531 | 304,028 | 17,125 |
| São Paulo + 1 OD zone | 167,463 | 412,442 | 25,133 |
| Metropolitan Region | 263,586 | 646,290 | 44,056 |

### Edge betweenness distribution

Normalized edge betweenness per sample:

| Sample | Median | 99th percentile | Max | Edges with eb = 0 |
|---|---:|---:|---:|---:|
| Sé subprefecture | 1.87e-03 | 5.67e-02 | 0.156 | 0.12% |
| Expanded center | 2.96e-04 | 2.44e-02 | 0.158 | 0.07% |
| São Paulo | 2.31e-05 | 7.15e-03 | 0.203 | 0.08% |
| São Paulo + 1 OD zone | 1.64e-05 | 5.12e-03 | 0.209 | 0.09% |
| Metropolitan Region | 1.00e-05 | 2.90e-03 | 0.143 | 0.11% |

### Maps

Each map has its own color scale, so a color does not mean the same value in
two maps. The histograms show the share of edges per quarter-decade bin of
normalized edge betweenness.

![Sé subprefecture](../plots/sp_graph_eb_sample_se.png)

![Expanded center](../plots/sp_graph_eb_sample_centro.png)

![São Paulo](../plots/sp_graph_eb_sample_sp.png)

![São Paulo + 1 OD zone](../plots/sp_graph_eb_sample_sp_buffer.png)

![São Paulo Metropolitan Region](../plots/sp_graph_eb_sample_rmsp.png)

## Findings

- **The boundary carries the paths in small areas.** In the expanded center,
  the mini-anel ring itself is among the highest-betweenness edges: shortest
  paths that would cross outside the area are forced along its edge. In the Sé
  subprefecture, the highest values are on the few axes that cross the
  whole area.
- **The backbone moves outward as the area grows.** In São Paulo the
  Marginais and the radial axes concentrate betweenness. With the buffer and
  in the metropolitan region, the highways and the Rodoanel take over, and
  the streets inside São Paulo lose relative weight.
- **The distribution widens and shifts left.** The median falls by about two
  orders of magnitude from Sé (1.9e-03) to the metropolitan region (1.0e-05),
  and the lowest positive values go from about 1e-07 to about 1e-11. Part of
  this comes from the `n(n - 1)` normalization, which grows much faster than
  the number of edges that carry the paths. The maximum stays between 0.14
  and 0.21 in every sample: a few edges always carry a large share of the
  paths.
- **The buffer changes the city's distribution only a little.** Adding one
  ring of OD zones moves the median from 2.3e-05 to 1.6e-05 and the 99th
  percentile from 7.2e-03 to 5.1e-03. The metropolitan region moves them
  further (1.0e-05 and 2.9e-03).
- **Limitation:** the samples are compared by their distributions and maps
  only. Comparing the same edges across samples (as the earlier SP vs.
  SP + neighbors analysis did) would need matching the edges by OSM id
  between networks.
