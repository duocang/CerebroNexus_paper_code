# One rule for panel letters and panel titles in every manuscript figure (topics/STANDARDS.md section 5):
# the letter (8 pt bold) sits at the top-left corner of the panel, and the title (7 pt bold) follows it on the
# same line, left-aligned, starting PANEL_TITLE_INDENT_MM from the panel's left edge. Both are placed relative to
# the panel (not the whole plot cell), so they stay on one line when a fixed-aspect panel leaves space above it.
# Use: ggplot(...) + labs(title = "...", tag = "a") + theme_panel_head()
# Legends go below the panel they belong to (legend.position = "bottom", or a key plot placed under the panel),
# never inside the plotting area or to its right.
PANEL_TITLE_INDENT_MM <- 4
theme_panel_head <- function(anchor = c("panel", "plot")) {
  # anchor "panel": for fixed-aspect image panels (letter and title follow the image);
  # anchor "plot": for charts with axis labels (letter at the far left of the cell, title over the labels too)
  anchor <- match.arg(anchor)
  ggplot2::theme(
    plot.title.position = anchor,
    plot.title = ggplot2::element_text(
      size = 7, face = "bold", hjust = 0, vjust = 1, family = "Arial", colour = "black",
      margin = ggplot2::margin(t = 0.35, b = 2, l = PANEL_TITLE_INDENT_MM, unit = "mm")
    ),
    plot.tag = ggplot2::element_text(size = 8, face = "bold", hjust = 0, vjust = -0.2, family = "Arial", colour = "black",
                                     margin = ggplot2::margin(b = 2, unit = "mm")),
    plot.tag.position = c(0, 1),
    plot.tag.location = anchor
  ) + if (anchor == "plot") ggplot2::theme(plot.tag = ggplot2::element_text(vjust = 1)) else ggplot2::theme()
}
# A header-only row (no panel), for a letter + title above a group of sub-plots that share it.
panel_header <- function(title, tag) {
  # a header has no panel of its own, so letter and title are placed relative to the whole row (left edge)
  ggplot2::ggplot() + ggplot2::labs(title = title, tag = tag) + ggplot2::theme_void() + theme_panel_head() +
    ggplot2::theme(plot.margin = ggplot2::margin(1, 0, 0, 0, "mm"), plot.title.position = "plot",
                   plot.tag.location = "plot", plot.tag = ggplot2::element_text(vjust = 1))
}
