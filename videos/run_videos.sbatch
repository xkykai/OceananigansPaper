#!/bin/bash
#SBATCH --partition=a3mega
#SBATCH --nodes=1
#SBATCH --gres=gpu:5
#SBATCH --cpus-per-task=80
#SBATCH --mem=800G
#SBATCH --job-name=ocepaper_videos
#SBATCH --output=logs/%x-%j.out
# One simulation per GPU: cylinder LES (listings/flow_around_cylinder.jl) and the baroclinic wave on the lat-lon,
# tripolar, rotated lat-lon and Yin-Yang grids (figures/regen drivers, corrected 180-day setup). Each video is
# rendered as soon as its runs finish.
# Usage: mkdir -p <rundir>/logs && sbatch -D <rundir> videos/run_videos.sbatch    (SMOKE=1 for a short test)
set -uo pipefail

P=${OCEPAPER:-$HOME/OceananigansPaper/.claude/worktrees/xk+videos}
RUNDIR=$PWD
source $HOME/env_nvhpc_26.5.sh
export JULIA_CUDA_MEMORY_POOL=none
export JULIA_NUM_THREADS=8
J="julia +1.12 --startup-file=no --project=$P/environments/oceananigans-0117"
IFS=, read -ra GPUS <<< "$CUDA_VISIBLE_DEVICES"
mkdir -p cylinder_les baroclinic_wave logs

hostname; date -u; nvidia-smi --query-gpu=index,name,memory.total --format=csv,noheader; git -C $P rev-parse --short HEAD
$J -e 'using Pkg; Pkg.precompile(); using CUDA; CUDA.versioninfo()'

if [ "${SMOKE:-0}" = 1 ]; then
    CYLINDER_STOP_TIME=1; STOP_DAYS=2; VIDEO_DAY=2; CYLINDER_VIDEO_START=0; CYLINDER_VIDEO_STOP=1; CHUNKS=3
    export CYLINDER_FRAMES_START=0
    export BAROCLINIC_PROGRESS=200
else
    CYLINDER_STOP_TIME=200; STOP_DAYS=180; VIDEO_DAY=180; CYLINDER_VIDEO_START=180; CYLINDER_VIDEO_STOP=200; CHUNKS=40
fi

# Same settings as the published 180-day runs: fixed Δt = 2 min, 60 substeps, SplitRungeKutta3, T noise 1e-2, no S noise
export BAROCLINIC_CFL=fixed BAROCLINIC_DT=120 BAROCLINIC_STOP_DAYS=$STOP_DAYS BAROCLINIC_OUTPUT_DAYS=0.25 \
       TIMESTEPPER=SplitRungeKutta3 NOISE_T=1e-2 NOISE_S=0

(
    cd cylinder_les
    CUDA_VISIBLE_DEVICES=${GPUS[0]} CYLINDER_CONFIG=les CYLINDER_STOP_TIME=$CYLINDER_STOP_TIME \
        OCEANANIGANS_PAPER_REGEN_HOOK=$P/videos/hooks/cylinder_les_frames.jl \
        $J $P/listings/flow_around_cylinder.jl > ../logs/cylinder_les.log 2>&1
    echo "cylinder_les simulation exit $? after ${SECONDS}s"
    CYLINDER_VIDEO_START=$CYLINDER_VIDEO_START CYLINDER_VIDEO_STOP=$CYLINDER_VIDEO_STOP \
        $J $P/videos/animate_cylinder_les.jl cylinder_les_video_frames.jld2 > ../logs/cylinder_video.log 2>&1
    echo "cylinder_les video exit $? after ${SECONDS}s"
) &

(
    cd baroclinic_wave
    gpu=1
    for grid in lat_lon tripolar rotated_lat_lon; do
        CUDA_VISIBLE_DEVICES=${GPUS[$gpu]} BAROCLINIC_FILENAME=baroclinic_wave_${grid}_fixed.jld2 \
            $J $P/figures/regen/baroclinic_wave_paper.jl $grid > ../logs/baroclinic_$grid.log 2>&1 &
        gpu=$((gpu + 1))
    done
    CUDA_VISIBLE_DEVICES=${GPUS[4]} BAROCLINIC_FILENAME=baroclinic_wave_yin_yang_fixed.jld2 \
        $J $P/figures/regen/baroclinic_wave_yinyang.jl > ../logs/baroclinic_yin_yang.log 2>&1 &
    wait
    echo "baroclinic simulations done after ${SECONDS}s"
    # A four-globe frame takes tens of seconds in CairoMakie, so the frames are rendered in parallel chunks and joined
    mkdir -p chunks; rm -f chunks/*
    for k in $(seq 1 $CHUNKS); do
        JULIA_NUM_THREADS=2 BAROCLINIC_RUNDIR=. BAROCLINIC_SNAPSHOT_DAY=$VIDEO_DAY BAROCLINIC_FRAME_STRIDE=1 \
            BAROCLINIC_FRAMERATE=40 BAROCLINIC_CHUNK=$k/$CHUNKS BAROCLINIC_OUT=chunks/$(printf %03d $k) \
            $J $P/figures/visualize_baroclinic_wave_with_yinyang.jl > ../logs/baroclinic_video_$k.log 2>&1 &
    done
    wait
    (cd chunks && ls [0-9]*.mp4 | sed "s/^/file '/; s/$/'/") > chunks/list.txt
    cp chunks/001.png baroclinic_wave_four_grids_day$VIDEO_DAY.png
    $J -e 'using CairoMakie; run(`$(CairoMakie.Makie.FFMPEG_jll.ffmpeg()) -loglevel error -f concat -safe 0 -i chunks/list.txt -c copy -y baroclinic_wave_four_grids.mp4`)'
    echo "baroclinic video exit $? after ${SECONDS}s ($(wc -l < chunks/list.txt) of $CHUNKS chunks)"
) &

wait
date -u
