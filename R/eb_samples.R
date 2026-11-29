#' Plot labels of the edge betweenness samples
eb_sample_labels <- c(
    se = "Sé subprefecture",
    centro = "Expanded center",
    sp = "São Paulo",
    sp_buffer = "São Paulo + 1 OD zone",
    rmsp = "São Paulo Metropolitan Region"
)

#' OD zones of an edge betweenness sample
#'
#' `se` and `centro` take the OD zones with at least half of their area
#' inside the Sé subprefecture or the mini-anel (rodízio) polygon. `sp` is
#' the municipality, `sp_buffer` adds the OD zones that touch it (as in
#' `download_graph(neighbors = TRUE)`), and `rmsp` is every OD zone.
#'
#' @param zones_path Path to the OD zones file.
#' @param sample One of `names(eb_sample_labels)`.
#' @param se_path Path to the Sé subprefecture polygon.
#' @param centro_path Path to the mini-anel polygon.
#' @return sf data frame of the OD zones of the sample.
select_sample_zones <- function(zones_path, sample, se_path, centro_path) {
    zones <- sf::st_make_valid(sf::st_read(zones_path, quiet = TRUE))
    in_sp <- zones$cd_municipio == 36
    if (sample %in% c("se", "centro")) {
        utm23s <- 31983
        poly <- sf::st_read(
            if (sample == "se") se_path else centro_path,
            quiet = TRUE
        )
        poly <- sf::st_union(sf::st_transform(poly, utm23s))
        geom <- sf::st_geometry(sf::st_transform(zones, utm23s))
        inside <- as.numeric(sf::st_area(sf::st_intersection(geom, poly)))
        hit <- lengths(sf::st_intersects(geom, poly)) > 0
        share <- numeric(length(geom))
        share[hit] <- inside / as.numeric(sf::st_area(geom[hit]))
        return(zones[share >= 0.5, ])
    }
    keep <- switch(
        sample,
        sp = in_sp,
        sp_buffer = in_sp |
            lengths(sf::st_intersects(zones, sf::st_union(zones[in_sp, ]))) >
                0,
        rmsp = rep(TRUE, nrow(zones))
    )
    zones[keep, ]
}

#' Edge betweenness and size of a sample network
#'
#' @param sample Sample id.
#' @param files Paths to the graphml and the edges geojson of the sample
#'   (from `download_zones_graph()`).
#' @return List with `eb`, from `calc_edge_betweenness()` (one value per edge,
#'   in the order of the edges file), and `summary`, a one-row data frame with
#'   the vertex and edge counts and the physical network length in km (one-way
#'   edges once, two-way streets, which have one edge per direction, halved).
calc_sample_eb <- function(sample, files) {
    g <- igraph::read_graph(files[1], format = "graphml")
    e <- sf::st_drop_geometry(sf::st_read(files[3], quiet = TRUE))
    stopifnot(igraph::ecount(g) == nrow(e))
    summary <- data.frame(
        sample = sample,
        label = eb_sample_labels[[sample]],
        n_vertices = igraph::vcount(g),
        n_edges = igraph::ecount(g),
        length_km = (sum(e$length[e$oneway]) +
            sum(e$length[!e$oneway]) / 2) /
            1000
    )
    list(eb = calc_edge_betweenness(g), summary = summary)
}

#' Map and histogram of the edge betweenness of a sample
#'
#' Map on a log color scale (single-hue blue ramp, line width as a redundant
#' channel), with the log-binned distribution beside it. Each sample has its own scale.
#'
#' @param edges_path Path to the edges geojson of the sample.
#' @param eb Normalized edge betweenness (per row of the edges file).
#' @param zones sf data frame of the OD zones of the sample (outline).
#' @param label Plot title.
#' @param path Output PNG path.
#' @return `path`.
plot_eb_sample <- function(edges_path, eb, zones, label, path) {
    utm23s <- 31983
    font <- "Helvetica"
    fig_w_cm <- 16
    ramp <- c("#b7d3f6", "#6da7ec", "#2a78d6", "#184f95", "#0d366b")
    ink <- "grey15"
    ink_2 <- "grey30"

    limits <- sf::st_transform(sf::st_union(zones), utm23s)
    geom <- sf::st_transform(
        sf::st_geometry(sf::st_read(edges_path, quiet = TRUE)),
        utm23s
    )
    stopifnot(length(geom) == length(eb))
    # 20 m is sub-pixel at city scale but cuts the vertex count sharply
    geom <- sf::st_simplify(geom, dTolerance = 20, preserveTopology = FALSE)

    pos <- eb[eb > 0]
    eb_floor <- stats::quantile(pos, 0.06, names = FALSE)
    lims <- c(eb_floor, max(pos))

    bb <- sf::st_bbox(limits)
    ratio <- unname((bb["ymax"] - bb["ymin"]) / (bb["xmax"] - bb["xmin"]))

    d <- sf::st_sf(eb = pmax(eb, eb_floor), geometry = geom)
    # high-betweenness edges paint last, on top of the mesh
    d <- d[order(d$eb), ]
    map <- ggplot2::ggplot(d) +
        ggplot2::geom_sf(
            data = limits,
            fill = NA,
            colour = "grey70",
            linewidth = 0.2
        ) +
        ggplot2::geom_sf(
            ggplot2::aes(colour = eb, linewidth = eb),
            lineend = "round"
        ) +
        ggplot2::scale_colour_gradientn(
            colours = ramp,
            transform = "log10",
            limits = lims,
            oob = scales::squish,
            guide = "none"
        ) +
        ggplot2::scale_linewidth_continuous(
            transform = "log10",
            limits = lims,
            range = c(0.04, 0.45),
            guide = "none"
        ) +
        ggspatial::annotation_scale(
            location = "br",
            width_hint = 0.25,
            height = grid::unit(0.1, "cm"),
            line_width = 0.4,
            bar_cols = c("grey25", "white"),
            line_col = "grey25",
            text_cex = 0.55,
            text_col = "grey25",
            text_family = font,
            pad_x = grid::unit(0.2, "cm"),
            pad_y = grid::unit(0.2, "cm")
        ) +
        ggspatial::annotation_north_arrow(
            location = "tr",
            height = grid::unit(0.6, "cm"),
            width = grid::unit(0.6, "cm"),
            pad_x = grid::unit(0.2, "cm"),
            pad_y = grid::unit(0.2, "cm"),
            style = ggspatial::north_arrow_minimal(
                line_width = 0.8,
                line_col = "grey25",
                fill = "grey25",
                text_size = 6,
                text_col = "grey25",
                text_family = font
            )
        ) +
        ggplot2::coord_sf(expand = FALSE) +
        ggplot2::labs(title = label) +
        ggplot2::theme_void(base_size = 8, base_family = font) +
        ggplot2::theme(
            plot.title = ggplot2::element_text(
                colour = ink,
                face = "bold",
                size = 8,
                hjust = 0,
                margin = ggplot2::margin(0, 0, 4, 0)
            ),
            plot.background = ggplot2::element_rect(
                fill = "white",
                colour = NA
            ),
            plot.margin = ggplot2::margin(2, 6, 2, 2)
        )

    # Log binning in quarter decades; zero-betweenness edges cannot sit on a
    # log axis but stay in the denominator (share of all edges).
    brk <- seq(
        floor(log10(min(pos)) * 4) / 4,
        ceiling(log10(max(pos)) * 4) / 4,
        by = 0.25
    )
    cnt <- as.integer(table(cut(
        log10(pos),
        brk,
        right = FALSE,
        include.lowest = TRUE
    )))
    b <- data.frame(
        mid = 10^(utils::head(brk, -1) + 0.125),
        lo = 10^utils::head(brk, -1),
        hi = 10^utils::tail(brk, -1),
        pct = 100 * cnt / length(eb)
    )
    b <- b[b$pct > 0, ]
    base <- min(b$pct) * 0.6
    lo_dec <- ceiling(log10(min(pos)))
    hi_dec <- floor(log10(max(pos)))
    x_breaks <- 10^seq(lo_dec, hi_dec, by = if (hi_dec - lo_dec > 4) 2 else 1)

    hist <- ggplot2::ggplot(b) +
        ggplot2::geom_rect(
            ggplot2::aes(
                xmin = lo,
                xmax = hi,
                ymin = base,
                ymax = pct,
                fill = mid
            )
        ) +
        ggplot2::scale_fill_gradientn(
            colours = ramp,
            transform = "log10",
            limits = lims,
            oob = scales::squish,
            guide = "none"
        ) +
        ggplot2::scale_x_log10(
            name = "Edge betweenness (normalized)",
            breaks = x_breaks,
            labels = scales::label_math(10^.x, format = log10)
        ) +
        ggplot2::scale_y_log10(
            name = "% of edges",
            breaks = 10^(-4:1),
            labels = c("0.0001", "0.001", "0.01", "0.1", "1", "10")
        ) +
        ggplot2::theme_classic(base_size = 7, base_family = font) +
        ggplot2::theme(
            axis.line = ggplot2::element_line(
                colour = ink_2,
                linewidth = 0.3
            ),
            axis.ticks = ggplot2::element_blank(),
            axis.title = ggplot2::element_text(size = 7, colour = ink),
            axis.text = ggplot2::element_text(size = 6, colour = ink_2),
            plot.background = ggplot2::element_rect(
                fill = "white",
                colour = NA
            ),
            plot.margin = ggplot2::margin(18, 8, 4, 8)
        )

    # The histogram keeps a fixed height, anchored to the bottom of the map,
    # so a tall map does not stretch it.
    fig_h_cm <- max(fig_w_cm * 2 / 3 * ratio + 0.6, 6)
    hist_h_cm <- min(5.5, fig_h_cm - 0.6)
    side <- patchwork::wrap_plots(
        patchwork::plot_spacer(),
        hist,
        ncol = 1,
        heights = grid::unit(c(1, hist_h_cm), c("null", "cm"))
    )
    p <- patchwork::wrap_plots(map, side, nrow = 1, widths = c(2, 1))

    dir.create(dirname(path), showWarnings = FALSE, recursive = TRUE)
    ragg::agg_png(
        path,
        width = fig_w_cm,
        height = fig_h_cm,
        units = "cm",
        res = 300,
        background = "white"
    )
    print(p)
    grDevices::dev.off()
    return(path)
}
