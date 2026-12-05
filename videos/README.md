# Videos

Videos of the LES flow around a cylinder and the four-grid baroclinic wave, from the same drivers and figure scripts
as the paper, in the `environments/oceananigans-0117` environment.

| Video | Simulation | Frames | Plot script |
|---|---|---|---|
| `cylinder_les/flow_around_cylinder_les.mp4` | `listings/flow_around_cylinder.jl` (LES), with `hooks/cylinder_les_frames.jl` adding ζ every 1/40 time unit from t = 182 | t = 182–200, 721 frames, 40 fps, 18 s | `animate_cylinder_les.jl` |
| `baroclinic_wave/baroclinic_wave_four_grids.mp4` | `figures/regen/baroclinic_wave_paper.jl` (lat-lon, tripolar, rotated) and `figures/regen/baroclinic_wave_yinyang.jl`, fixed Δt = 2 min, SplitRungeKutta3, 180 days | every 0.25 days, 721 frames, 40 fps, 18 s | `figures/visualize_baroclinic_wave_with_yinyang.jl` |

`run_videos.sbatch` runs the five simulations on one node, one GPU each, and renders each video when its runs
finish (about 9 hours, mostly the cylinder). Pass `-p a3` to `sbatch` when a3mega nodes fail to boot.

```bash
mkdir -p ~/ocepaper-videos/logs
sbatch -D ~/ocepaper-videos videos/run_videos.sbatch            # SMOKE=1 for a short end-to-end test
```

The initial temperature noise is unseeded, so each baroclinic run differs. All four grids grow to max|u| ≈ 10 m/s
after about 100 days, and a run can end in a `DomainError`; rerun it, then render again with
`BAROCLINIC_FILE_<GRID>` pointing at the new file.

To redo only the cylinder window from an existing run, start from its saved fields (every 2 time units) in a new
directory, since the listing overwrites its output files:
`CYLINDER_RESTART_FILE=<run>/flow_around_cylinder_les_ReInf_Ny2048_fields.jld2 CYLINDER_RESTART_TIME=180`.
