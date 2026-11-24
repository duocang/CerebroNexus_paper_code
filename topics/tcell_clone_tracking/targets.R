# T-cell clone tracking figure. It is redrawn from the committed tables in
# results/ and results/captures/ plus the per-cell plot inputs that prepare_inputs.R reads
# from the 398K-cell CRB (too large to commit). Set TCELL_INPUTS to the folder
# holding tcell.rds (run.sh figures writes it to $TCELL_WORK/inputs); without
# it this topic adds no targets.
source("topics/tcell_clone_tracking/scripts/figures.R")
tcell_inputs <- Sys.getenv("TCELL_INPUTS")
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
