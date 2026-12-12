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

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
GENOMESDIR="/cluster/projects/nn9864k/mhex/metagenomics/DRep/dereplicated_genomes_high_medium"
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/ResFinder"
# Create output directory if it does not exist
mkdir -p "${OUTDIR}"

# Load mamba environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/dacal748/mamba_envs/argNorm-1.1.0
echo "ResFinder environment activated."
date +%d\ %b\ %T

# Get the genomes fasta files
GENOME_FILES=("${GENOMESDIR}"/*.fa)
# Check if any genome files were found
if [ ${#GENOME_FILES[@]} -eq 0 ]; then
    echo "No genome fasta files found in ${GENOMESDIR}. Exiting."
    exit 1
fi

# Iterate through each genome file and run ResFinder
for GENOME_FILE in "${GENOME_FILES[@]}"; do

    # Get the base name of the genome file (without extension) for output naming
    GENOME_BASENAME=$(basename "${GENOME_FILE}" .fa)

    # Run ResFinder for the current genome file
    echo "Running ResFinder for ${GENOME_BASENAME}..."
    date +%d\ %b\ %T
    run_resfinder.py \
        --inputfasta "$GENOME_FILE" \
        --outputPath "$OUTDIR/$GENOME_BASENAME" \
        --species "Other" \
        --min_cov 0.6 \
        --threshold 0.8 \
        --acquired \
        --point

    echo "ResFinder completed for ${GENOME_BASENAME}."
    date +%d\ %b\ %T
done

# Merge ResFinder results into a single file
echo "Merging ResFinder results..."
date +%d\ %b\ %T

MERGED_OUTPUT="${OUTDIR}/resfinder_results.tsv"

# Write header to merged output file
echo -e "Genome\t$(head -n 1 ${OUTDIR}/S1_15/ResFinder_results_tab.txt)" > "$MERGED_OUTPUT"

# Append results from each genome to the merged output file
for RESFILE in "${OUTDIR}"/*/ResFinder_results_tab.txt; do
    GENOME_NAME=$(basename "$(dirname "$RESFILE")")
    tail -n +2 "$RESFILE" | awk -v genome="$GENOME_NAME" -F'\t' '{print genome"\t"$0}' >> "$MERGED_OUTPUT"
done

echo "Merging completed. Merged results saved to ${MERGED_OUTPUT}."
date +%d\ %b\ %T