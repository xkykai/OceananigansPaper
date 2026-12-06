# Float32 vorticity frames over the plotted window x ∈ [-3, 21], y ∈ [-4, 4], CYLINDER_FRAMES_PER_TIME (default 20)
# per unit time from t = CYLINDER_FRAMES_START (default 164), for the video. CYLINDER_STOP_TIME shortens the run
# (default: the listing's stop_time). CYLINDER_RESTART_FILE / CYLINDER_RESTART_TIME start from the u and v of an
# earlier run's fields file (written every 2 time units).
function regen_hook!(sim)
    model = sim.model
    u, v, w = model.velocities
    haskey(ENV, "CYLINDER_STOP_TIME") && (sim.stop_time = parse(Float64, ENV["CYLINDER_STOP_TIME"]))

    if haskey(ENV, "CYLINDER_RESTART_FILE")
        t₀ = parse(Float64, ENV["CYLINDER_RESTART_TIME"])
        ut = FieldTimeSeries(ENV["CYLINDER_RESTART_FILE"], "u"; backend=OnDisk())
        vt = FieldTimeSeries(ENV["CYLINDER_RESTART_FILE"], "v"; backend=OnDisk())
        n = findfirst(t -> abs(t - t₀) < 1e-6, ut.times)
        set!(u, Array(interior(ut[n])))
        set!(v, Array(interior(vt[n])))
        model.clock.time = t₀
        @info "restarted from $(ENV["CYLINDER_RESTART_FILE"]) at t = $t₀"
    end

    x = Array(xnodes(model.grid, Face()))
    y = Array(ynodes(model.grid, Face()))
    i = findfirst(≥(-3), x):findlast(≤(21), x)
    j = findfirst(≥(-4), y):findlast(≤(4), y)
    start = parse(Float64, get(ENV, "CYLINDER_FRAMES_START", "164"))
    interval = 1 / parse(Float64, get(ENV, "CYLINDER_FRAMES_PER_TIME", "20"))
    sim.output_writers[:frames] = JLD2Writer(model, (; ζ = ∂x(v) - ∂y(u)),
                                             filename = "cylinder_les_video_frames.jld2",
                                             schedule = SpecifiedTimes(collect(start:interval:sim.stop_time)),
                                             indices = (i, j, :),
                                             array_type = Array{Float32},
                                             overwrite_files = true)
    return nothing
end
