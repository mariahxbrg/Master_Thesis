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
CONTIGSDIR="/cluster/projects/nn9864k/mhex/metagenomics/megahit"
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/ResFinder_contigs_megahit"
# Create output directory if it does not exist
mkdir -p "${OUTDIR}"

# Load mamba environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/dacal748/mamba_envs/argNorm-1.1.0
echo "ResFinder environment activated."
date +%d\ %b\ %T

# Input list containing paths to the MEGAHIT contig files 
CONTIGS_LIST="${CONTIGSDIR}/assemblies.txt"

# Check that the list exists 
if [ ! -f "${CONTIGS_LIST}" ]; then 
    echo "ERROR: Contig list not found: ${CONTIGS_LIST}" 
    exit 1 
fi

while read -r CONTIG_FILE; do	

    # Skip empty lines 
    [ -z "${CONTIG_FILE}" ] && continue

    # Check that the contig file exists 
    if [ ! -f "${CONTIG_FILE}" ]; then 
        echo "ERROR: Contig file not found: ${CONTIG_FILE}" 
        exit 1 
    fi
    
    # Get the base name of the contig file (without extension) for output naming
    CONTIG_BASENAME=$(basename "$(dirname "${CONTIG_FILE}")")

    # Run ResFinder for the current contig file
    echo "Running ResFinder for ${CONTIG_BASENAME}..."
    date +%d\ %b\ %T
    run_resfinder.py \
        --inputfasta "${CONTIG_FILE}" \
        --outputPath "${OUTDIR}/${CONTIG_BASENAME}" \
        --species "Other" \
        --min_cov 0.6 \
        --threshold 0.8 \
        --acquired 

    echo "ResFinder completed for ${CONTIG_BASENAME}."
    date +%d\ %b\ %T
done < "${CONTIGS_LIST}"


# Merge ResFinder results into a single file
echo "Merging ResFinder results..."
date +%d\ %b\ %T

MERGED_OUTPUT="${OUTDIR}/resfinder_results_megahit.tsv"

# Write header to merged output file
echo -e "Sample\t$(head -n 1 ${OUTDIR}/S1/ResFinder_results_tab.txt)" > "$MERGED_OUTPUT"

# Append results from each genome to the merged output file
for RESFILE in "${OUTDIR}"/*/ResFinder_results_tab.txt; do
    SAMPLE_NAME=$(basename "$(dirname "$RESFILE")")
    tail -n +2 "$RESFILE" | awk -v sample="$SAMPLE_NAME" -F'\t' '{print sample"\t"$0}' >> "$MERGED_OUTPUT"
done

echo "Merging completed. Merged results saved to ${MERGED_OUTPUT}."
date +%d\ %b\ %T