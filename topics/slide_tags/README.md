# Slide-tags melanoma | Tracking an expanded TCRβ sequence

[Figure PDF](figures/Slide-tags.pdf) · [PNG](figures/Slide-tags.png) · [Supplementary Movie 1](figures/Supplementary-Movie-1.mp4) · [Spatial enrichment](figures/enrichment.tsv) · [Marker detection](figures/expression_summary.tsv) · [Checksums](figures/provenance.json)

This example is independent of the numbered draft. It links expression, tissue coordinates and the TCRβ CDR3 amino acid sequence CASRASNEQFF in one melanoma specimen.

## Reproduce from the paper code root

Use a separate checkout of the [Linked views implementation](https://github.com/duocang/CerebroNexus/commit/310a7b61b0de63fe78933ce4e1db3b1201c7ad2c). The packaged v8.6.0 release predates these Viewer controls. Install the checkout’s R dependencies including HDF5 support, plus pkgload, rhdf5, digest, jsonlite, ggplot2, patchwork and ragg. Provide Arial, Cairo support in R, Google Chrome, curl, FFmpeg with libass and libx264, and ffprobe on the workstation. Rscript and the command-line tools must be on PATH.

The commands below assume an activated Python environment and an unused sibling checkout path. For an existing checkout, supply its path to --cnx and verify the revision before running.

```powershell
git clone --branch feat/linked-views-selection-tracing --single-branch https://github.com/duocang/CerebroNexus.git ../CerebroNexus_slidetags
git -C ../CerebroNexus_slidetags checkout --detach 310a7b61b0de63fe78933ce4e1db3b1201c7ad2c
python -m pip install -r topics/slide_tags/requirements.txt
python topics/slide_tags/run.py ../data/large-examples --cnx ../CerebroNexus_slidetags --all
```

For a clean run use an empty writable data directory outside Git. The Viewer checkout's run-demo.R downloads four public inputs, builds the annotated H5AD and creates the CRB and HDF5 files. The runner starts Shiny on loopback, verifies selections at 1280 × 900 and 1580 × 1000, records a fresh browser session, renders the figure and checks the movie by decoding it. Completed runs replace the six files in figures/. Each session retains local frames, geometry, exported IDs and logs in an ignored timestamped build folder.

- Add --reuse to skip run-demo.R when the same build and source data are already present.
- Replace --all with --verify-only for selection replay and geometry capture without a movie.
- To replot a completed recording, use the same data root and replace the session path below.

```powershell
python topics/slide_tags/run.py ../data/large-examples --render topics/slide_tags/build/YYYYMMDD-HHMMSS
```

Tested on Windows with Python 3.11.15, Playwright 1.64.0, FFmpeg 8.1.2 and R 4.6.1 (pkgload 1.5.3, rhdf5 2.56.1, jsonlite 2.0.0, digest 0.6.39, ggplot2 4.0.4, patchwork 1.3.2 and ragg 1.5.2). The manifest identifies the exact distributed files. Recorded gesture duration, PDF metadata, browser rendering and font metrics can vary between runs.

## What the outputs show

**a** is a vector detail from the real Viewer. verify.py records the 83 SVG curves and hovered path in a common coordinate system. detail.R checks the hovered path against the selection and validates the UMAP and tissue coordinates against the source embeddings to within 0.001 CSS pixels. The inset magnifies UMAP positions fivefold. The receptor view shows the most frequent sequence only.

**b–d** use 1,020 CD8 nuclei for the spatial maps and 761 with a reported TCRβ sequence for the frequency comparison. The two-sided Fisher test compares 72/403 versus 11/358. The conditional odds ratio and 95% interval describe the within-specimen table. **e–f** show GZMB for the selected nuclei on the same Viewer scale. Other nuclei are grey.

**g** compares transcript detection in the selected group (filled) and other CD8 nuclei with reported TCRβ sequences (open). Sample sizes are in that order. analyse.R uses positive RNA matrix values for detection. The joint row in the TSV denotes GZMB detected and TOX undetected. Differences are percentage points, target minus other, within each compartment. The adjusted column uses a linear probability model with log total counts. The matched column uses up to five nearest spatial controls in the same compartment with a depth ratio of 0.8–1.25, averaging controls per target before averaging targets. Controls can be reused. These are exploratory checks in one specimen. Undetected RNA does not establish protein absence or functional state. A shared TCRβ sequence does not establish an identical paired receptor.

**Supplementary Movie 1** records Chrome interactions with a cursor indicator and eight timed captions. The silent H.264 movie is 1580 × 1080 at 30 fps. It shows a switch to GZMB and an intersection with an author preset, followed by saving, clearing and restoring the 40 matching nuclei.

## Source and membership checks

source.R independently verifies SHA-256 hashes for the MultiGATE melanoma RNA H5AD, SCP2176 cluster and spatial files and Russell et al. Supplementary Table 9. It checks barcode alignment and rotates the tissue coordinates by 180 degrees for comparison with the published map. Input URLs and hashes are in source.R. figure.R checks all 2,535 scaled GZMB values and their maximum, the 83 exported CASRASNEQFF members and the restored 40-member subset against the input data. The saved view in inputs/ fixes the reference selection. The two shared manuscript helpers provide selection replay and title alignment.
