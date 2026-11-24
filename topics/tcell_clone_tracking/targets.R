# T-cell clone tracking figure. It is redrawn from what is committed under results/: the tables, results/captures/
# and results/inputs/tcell.rds (the per-cell plot input that prepare_inputs.R makes from the 398K-cell CRB). Set
# TCELL_INPUTS to use another folder with tcell.rds; with neither this topic adds no targets.
source("topics/tcell_clone_tracking/scripts/figures.R")
tcell_inputs <- Sys.getenv(
  "TCELL_INPUTS",
  "topics/tcell_clone_tracking/results/inputs"
)
targets_tcell_clone_tracking <- if (
  nzchar(tcell_inputs) && file.exists(file.path(tcell_inputs, "tcell.rds"))
) {
  list(
    tar_target(
      tcell_plot_inputs,
      file.path(tcell_inputs, "tcell.rds"),
      format = "file"
    ),
    tar_target(
      tcell_tables,
      Sys.glob("topics/tcell_clone_tracking/results/*.csv"),
      format = "file"
    ),
    tar_target(
      tcell_captures,
      Sys.glob(
        "topics/tcell_clone_tracking/results/captures/tcell-linked-primary.*"
      ),
      format = "file"
    ),
    tar_target(
      tcell_figure,
      {
        tcell_plot_inputs
        tcell_tables
        tcell_captures
        draw_tcell_figure(
          dirname(tcell_plot_inputs),
          "topics/tcell_clone_tracking/results",
          "topics/tcell_clone_tracking/results/captures",
          "topics/tcell_clone_tracking/figures"
        )
      },
      format = "file"
    )
  )
} else {
  list()
}
