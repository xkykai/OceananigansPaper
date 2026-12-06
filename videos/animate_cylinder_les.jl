# LES panel of figures/regen/animate_cylinder.jl as its own video, from the ζ frames written by
# videos/hooks/cylinder_les_frames.jl. Same x limits, colour map and immersed-cell colour as the paper figure,
# with y cropped to ±3 for a wider frame.
# Usage: julia --project=environments/oceananigans-0117 videos/animate_cylinder_les.jl cylinder_les_video_frames.jld2
# Env: CYLINDER_VIDEO_START / CYLINDER_VIDEO_STOP (default 164 / 200), VIDEO_FRAMERATE (default 40)
using Oceananigans, CairoMakie

ζt = FieldTimeSeries(ARGS[1], "ζ"; backend=OnDisk())
t = ζt.times
t₀ = parse(Float64, get(ENV, "CYLINDER_VIDEO_START", "164"))
t₁ = parse(Float64, get(ENV, "CYLINDER_VIDEO_STOP", "200"))
frames = findall(τ -> t₀ - 1e-6 ≤ τ ≤ t₁ + 1e-6, t)
framerate = parse(Int, get(ENV, "VIDEO_FRAMERATE", "40"))
@info "frames" length(frames) t[first(frames)] t[last(frames)] framerate

fig = Figure(size=(1110, 470))
ax = Axis(fig[1, 1], width=1040, height=260, xlabel="x", ylabel="y")
n = Observable(first(frames))
ζn = @lift ζt[$n]
heatmap!(ax, ζn; nan_color=:gray, colormap=:balance, colorrange=(-4, 4))
xlims!(ax, -3, 21); ylims!(ax, -3, 3)
text!(ax, 0.01, 0.95, align=(:left, :top), space=:relative, text="LES (Re → ∞)")
resize_to_layout!(fig)

record(fig, "flow_around_cylinder_les.mp4", frames; framerate) do nn
    n[] = nn
end
