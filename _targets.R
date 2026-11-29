library(targets)

tar_option_set(
    packages = c("sf", "igraph", "Matrix"),
    # controller = crew::crew_controller_local(workers = 4)
)

tar_source()

list(
    # TRUE downloads only the Sé and República districts
    tar_target(test, FALSE),
    tar_target(
        zones_file,
        "data-raw/zona_origem_destino.geojson",
        format = "file"
    ),
    tar_target(download_script, "py/download_graph.py", format = "file"),
    tar_target(
        graph_files,
        {
            download_script
            download_graph(zones_file, test = test)
        },
        format = "file"
    ),
    tar_target(g, read_graph(graph_files[1], format = "graphml")),
    tar_target(v, st_read(graph_files[2])),
    tar_target(e, st_read(graph_files[3])),
    tar_target(eb_timed, time_edge_betweenness(g)),
    tar_target(eb, eb_timed$eb),
    tar_target(
        eb_sample_grid,
        # frac = 1 is the exact eb, timed in eb_timed instead of resampled
        expand.grid(
            frac = c(0.01, 0.05, 0.10, 0.25, 0.50, 0.75, 0.90),
            rep = 1:10
        )
    ),
    tar_target(
        eb_sample_metrics,
        eval_sampled_edge_betweenness(
            g,
            eb,
            eb_sample_grid$frac,
            eb_sample_grid$rep
        ),
        pattern = map(eb_sample_grid)
    ),
    tar_target(
        eb_sample_results,
        add_exact_eb_metrics(eb_sample_metrics, eb_timed$secs)
    ),
    tar_target(
        eb_sample_plot_file,
        plot_eb_sampling(
            eb_sample_results,
            if (test) {
                "plots/sp_graph_test_eb_sampling.png"
            } else {
                "plots/sp_graph_eb_sampling.png"
            }
        ),
        format = "file"
    ),
    # Border effect: exact edge betweenness on nested areas, Sé -> RMSP
    tar_target(
        eb_samples,
        if (test) "se" else c("se", "centro", "sp", "sp_buffer", "rmsp")
    ),
    tar_target(se_file, "data-raw/subprefeitura_se.geojson", format = "file"),
    tar_target(centro_file, "data-raw/minianel.geojson", format = "file"),
    tar_target(
        sample_zones,
        select_sample_zones(zones_file, eb_samples, se_file, centro_file),
        pattern = map(eb_samples),
        iteration = "list"
    ),
    tar_target(
        sample_graph_files,
        {
            download_script
            download_zones_graph(
                sample_zones,
                paste0(
                    if (test) "sp_graph_test" else "sp_graph",
                    "_eb_",
                    eb_samples
                )
            )
        },
        pattern = map(eb_samples, sample_zones),
        format = "file",
        iteration = "list"
    ),
    tar_target(
        sample_eb,
        calc_sample_eb(eb_samples, sample_graph_files),
        pattern = map(eb_samples, sample_graph_files),
        iteration = "list"
    ),
    tar_target(
        eb_samples_table,
        do.call(rbind, lapply(sample_eb, `[[`, "summary"))
    ),
    tar_target(
        eb_samples_table_file,
        {
            path <- if (test) {
                "data/sp_graph_test_eb_samples.csv"
            } else {
                "data/sp_graph_eb_samples.csv"
            }
            write.csv(eb_samples_table, path, row.names = FALSE)
            path
        },
        format = "file"
    ),
    tar_target(
        eb_samples_plot_files,
        plot_eb_sample(
            sample_graph_files[3],
            sample_eb$eb,
            sample_zones,
            eb_sample_labels[[eb_samples]],
            paste0(
                "plots/",
                if (test) "sp_graph_test" else "sp_graph",
                "_eb_sample_",
                eb_samples,
                ".png"
            )
        ),
        pattern = map(eb_samples, sample_graph_files, sample_eb, sample_zones),
        format = "file"
    ),
    tar_target(k, degree(g)),
    tar_target(l, calc_avg_shortest_dist(g)),
    tar_target(c, calc_directed_clustering(g)),
    tar_target(g_random, generate_random_graph(g)),
    tar_target(v_results, join_vertices_results(v, k, l, c)),
    tar_target(e_results, join_edge_results(e, eb)),
    tar_target(g_random_params, export_random_graph_params(g_random)),
    tar_target(
        v_results_file,
        export_geojson(
            v_results,
            if (test) {
                "data/sp_graph_test_nodes_results.geojson"
            } else {
                "data/sp_graph_nodes_results.geojson"
            }
        ),
        format = "file"
    ),
    tar_target(
        e_results_file,
        export_geojson(
            e_results,
            if (test) {
                "data/sp_graph_test_edges_results.geojson"
            } else {
                "data/sp_graph_edges_results.geojson"
            }
        ),
        format = "file"
    )
)
