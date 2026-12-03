# Videos

Videos of the LES flow around a cylinder and the four-grid baroclinic wave, from the same drivers and figure scripts
as the paper, in the `environments/oceananigans-0117` environment.

| Video | Simulation | Frames | Plot script |
|---|---|---|---|
| `cylinder_les/flow_around_cylinder_les.mp4` | `listings/flow_around_cylinder.jl` (LES), with `hooks/cylinder_les_frames.jl` adding ζ every 1/12 time unit | t = 100–200, 60 fps, 20 s | `animate_cylinder_les.jl` |
| `baroclinic_wave/baroclinic_wave_four_grids.mp4` | `figures/regen/baroclinic_wave_paper.jl` (lat-lon, tripolar, rotated) and `figures/regen/baroclinic_wave_yinyang.jl`, fixed Δt = 2 min, SplitRungeKutta3, 180 days | every 0.25 days, 40 fps, 18 s | `figures/visualize_baroclinic_wave_with_yinyang.jl` |

`run_videos.sbatch` runs the five simulations on one a3mega node, one GPU each, and renders each video when its
runs finish. The environment needs a `LocalPreferences.toml` that selects the local CUDA 12.9 runtime from
`~/env_nvhpc_26.5.sh`:

```toml
[CUDA_Compiler_jll]
local = "true"
version = "12.9"

[CUDA_Runtime_jll]
local = "true"
version = "12.9"
```

```bash
mkdir -p ~/ocepaper-videos/logs
sbatch -D ~/ocepaper-videos videos/run_videos.sbatch            # SMOKE=1 for a short end-to-end test
```
