# Float32 vorticity frames over the plotted window x ∈ [-3, 21], y ∈ [-4, 4], CYLINDER_FRAMES_PER_TIME (default 12)
# per unit time, for the video. CYLINDER_STOP_TIME shortens the run (default: the listing's stop_time).
function regen_hook!(sim)
    u, v, w = sim.model.velocities
    grid = sim.model.grid
    x = Array(xnodes(grid, Face()))
    y = Array(ynodes(grid, Face()))
    i = findfirst(≥(-3), x):findlast(≤(21), x)
    j = findfirst(≥(-4), y):findlast(≤(4), y)
    interval = 1 / parse(Float64, get(ENV, "CYLINDER_FRAMES_PER_TIME", "12"))
    sim.output_writers[:frames] = JLD2Writer(sim.model, (; ζ = ∂x(v) - ∂y(u)),
                                             filename = "cylinder_les_video_frames.jld2",
                                             schedule = TimeInterval(interval),
                                             indices = (i, j, :),
                                             array_type = Array{Float32},
                                             overwrite_files = true)
    haskey(ENV, "CYLINDER_STOP_TIME") && (sim.stop_time = parse(Float64, ENV["CYLINDER_STOP_TIME"]))
    return nothing
end
