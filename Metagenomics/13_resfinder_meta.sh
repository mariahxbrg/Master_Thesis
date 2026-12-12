#!/bin/bash

## Job name:
#SBATCH --job-name=MG_13
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=5-00:00:00
## Other parameters:
#SBATCH --mem=120G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=30
#SBATCH --partition=normal
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_13_ResFinder-%j.out
### Basic usage help for this script ###

print_usage() {
        echo "Usage: sbatch --array=1-<arrayindex> $0 <arraylist>"
    }

if [ $# -lt 1 ]
        then
                print_usage
                exit 1
    fi

# Get input from array list
ARRAYLIST="$1"

# Exit if SLURM_ARRAY_TASK_ID is not set (not running as array job)
if [ -z "${SLURM_ARRAY_TASK_ID}" ]; then
    echo "Error: This script must be run as a SLURM array job with --array option"
    exit 1
fi

CONTIG_FILE=$(head -n "${SLURM_ARRAY_TASK_ID}" "${ARRAYLIST}" | tail -n 1)

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
CONTIGSDIR="/cluster/projects/nn9864k/mhex/metagenomics/metaspades"
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/ResFinder_contigs_metaspades"
# Create output directory if it does not exist
mkdir -p "${OUTDIR}"

# Load mamba environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/dacal748/mamba_envs/argNorm-1.1.0
echo "ResFinder environment activated."
date +%d\ %b\ %T

# Get sample base name from contig file
SAMPLE_BASENAME=$(basename "$(dirname "$CONTIG_FILE")")

# Run ResFinder for the current sample
echo "Running ResFinder for ${SAMPLE_BASENAME}..."
date +%d\ %b\ %T

run_resfinder.py \
    --inputfasta "$CONTIG_FILE" \
    --outputPath "$OUTDIR/$SAMPLE_BASENAME" \
    --species "Other" \
    --min_cov 0.6 \
    --threshold 0.8 \
    --acquired 

echo "ResFinder completed for ${SAMPLE_BASENAME}."
date +%d\ %b\ %T

# Merge ResFinder results into a single file
echo "Merging ResFinder results..."
date +%d\ %b\ %T

MERGED_OUTPUT="${OUTDIR}/resfinder_results_metaspades.tsv"

# Write header to merged output file
echo -e "Sample\t$(head -n 1 ${OUTDIR}/S1/ResFinder_results_tab.txt)" > "$MERGED_OUTPUT"

# Append results from each genome to the merged output file
for RESFILE in "${OUTDIR}"/*/ResFinder_results_tab.txt; do
    SAMPLE_NAME=$(basename "$(dirname "$RESFILE")")
    tail -n +2 "$RESFILE" | awk -v sample="$SAMPLE_NAME" -F'\t' '{print sample"\t"$0}' >> "$MERGED_OUTPUT"
done

echo "Merging completed. Merged results saved to ${MERGED_OUTPUT}."
date +%d\ %b\ %T