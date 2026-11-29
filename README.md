# spnetworkr

Network analysis of the São Paulo street network. The pipeline downloads the
drivable road graph from OpenStreetMap (via OSMnx), restricted to the São Paulo
municipality zones of the Origin–Destination survey, and computes
node- and edge-level metrics with igraph.

## Metrics

- **Nodes**
  - `k`: degree
  - `l`: average shortest-path distance (inverse of normalized out-closeness)
  - `c`: weighted directed clustering coefficient
- **Edges**
  - `eb`: edge betweenness, normalized by `n(n - 1)`
- **Random baseline**: mean `l` and `c` for a degree-preserving random graph
  (configuration model)

## Requirements

- R with [renv](https://rstudio.github.io/renv/) (packages: `targets`, `sf`,
  `igraph`, `Matrix`)
- [uv](https://docs.astral.sh/uv/) for the Python download script
  (dependencies are declared inline in `py/download_graph.py`)

## Usage

```r
renv::restore()
targets::tar_make()
```

To run on a small area (Sé and República districts only), set
`tar_target(test, TRUE)` in `_targets.R`.

## Outputs

Written to `data/`:

- `sp_graph.graphml`, `sp_graph_nodes.geojson`, `sp_graph_edges.geojson`: raw network
- `sp_graph_nodes_results.geojson`: nodes with `k`, `l`, `c`
- `sp_graph_edges_results.geojson`: edges with `eb`

Plots are written to `plots/`:

- `sp_graph_eb_sampling.png`: Spearman, RMSE, MAE and run time of edge
  betweenness estimated from random source-vertex samples (1-90%, 10 reps),
  against the exact `eb` (shown at 100% with its own run time); the table is
  `targets::tar_read(eb_sample_results)`

Border effect on nested areas: exact edge betweenness (all pairs of each
graph, normalized by `n(n - 1)`) on five networks, each a union of OD zones:
Sé subprefecture (`se`), expanded center (`centro`, the mini-anel/rodízio
area), São Paulo (`sp`), São Paulo plus the OD zones that touch it
(`sp_buffer`) and the whole metropolitan region (`rmsp`). `se` and `centro`
take the zones with at least half of their area inside the GeoSampa polygons
in `data-raw/` (layers `geoportal:subprefeitura` and
`geoportal:restricao_circulacao_veiculo_mian`).

- `plots/sp_graph_eb_sample_<sample>.png`: map and histogram of `eb` per sample
- `data/sp_graph_eb_samples.csv`: vertices, edges and network length (km,
  two-way streets counted once) per sample
- `data/sp_graph_eb_<sample>*`: raw network of each sample

Test runs use the `sp_graph_test` prefix (and only the `se` sample).
Random-graph parameters are available via
`targets::tar_read(g_random_params)`.

## Structure

```
_targets.R               pipeline definition
R/download_graph.R       builds the study-area polygon and calls the Python script
R/calc_graph.R           metric calculations and exports
py/download_graph.py     OSMnx download and GraphML/GeoJSON export
R/eb_samples.R           nested-area edge betweenness samples
data-raw/                OD survey zones, Sé subprefecture and mini-anel polygons
```
