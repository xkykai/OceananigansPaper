# LES panel of figures/regen/animate_cylinder.jl as its own video, from the ζ frames written by
# videos/hooks/cylinder_les_frames.jl. Same limits, colour map and immersed-cell colour as the paper figure.
# Usage: julia --project=videos animate_cylinder_les.jl cylinder_les_video_frames.jld2
# Env: CYLINDER_VIDEO_START / CYLINDER_VIDEO_STOP (default 100 / 200), VIDEO_FRAMERATE (default 60),
#      VIDEO_OUT (default flow_around_cylinder_les.mp4)
using Oceananigans, CairoMakie, Printf

ζt = FieldTimeSeries(ARGS[1], "ζ"; backend=OnDisk())
t = ζt.times
t₀ = parse(Float64, get(ENV, "CYLINDER_VIDEO_START", "100"))
t₁ = parse(Float64, get(ENV, "CYLINDER_VIDEO_STOP", "200"))
frames = findall(τ -> t₀ - 1e-6 ≤ τ ≤ t₁ + 1e-6, t)
framerate = parse(Int, get(ENV, "VIDEO_FRAMERATE", "60"))
@info "frames" length(frames) t[first(frames)] t[last(frames)] framerate

fig = Figure(size=(1110, 470))
ax = Axis(fig[1, 1], aspect=3, xlabel="x", ylabel="y")
n = Observable(first(frames))
ζn = @lift ζt[$n]
heatmap!(ax, ζn; nan_color=:gray, colormap=:balance, colorrange=(-4, 4))
xlims!(ax, -3, 21); ylims!(ax, -4, 4)
text!(ax, 0.01, 0.95, align=(:left, :top), space=:relative, text="LES (Re → ∞)")
Label(fig[0, 1], @lift(@sprintf("t = %.2f", t[$n])), tellwidth=false)
resize_to_layout!(fig)

record(fig, get(ENV, "VIDEO_OUT", "flow_around_cylinder_les.mp4"), frames; framerate) do nn
    n[] = nn
end
