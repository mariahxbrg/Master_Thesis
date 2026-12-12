#!/bin/bash

## Job name:
#SBATCH --job-name=MG_6_1
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=5-00:00:00
## Other parameters:
#SBATCH --mem=140G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=30
#SBATCH --partition=bigmem
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_6_1_CONCOT-%A_%a.out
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
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics"
FILTDIR="${OUTDIR}/bowtie2_meta"
PROCDIR="${OUTDIR}/CONCOT_meta"
REPORTDIR="${OUTDIR}/reports/binning"
# Create output directories if they do not exist
mkdir -p "${PROCDIR}"
mkdir -p "${REPORTDIR}"

# Load conda environment for CONCOT
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/CONCOT-1.0.0
echo "CONCOT-1.0.0 environment activated."

# Get sample base name from the directory where fasta is located
SAMPLE_BASENAME=$(basename "$(dirname "$CONTIG_FILE")")
# Define the bam file
BAM_FILE="${FILTDIR}/${SAMPLE_BASENAME}_sorted.bam"
# Define sample output directory
SAMPLE_OUTDIR="${PROCDIR}/${SAMPLE_BASENAME}"
mkdir -p "${SAMPLE_OUTDIR}"

# Run CONCOT
echo "Running CONCOT for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

# Step 1: cut contigs into smaller parts
echo "Step 1: Cutting contigs into smaller parts for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T
cut_up_fasta.py "$CONTIG_FILE" -c 1500 -o 0 --merge_last -b "${SAMPLE_OUTDIR}/contigs_1_5K.bed" > "${SAMPLE_OUTDIR}/contigs_1_5K.fasta"

# Step 2: generate table with coverage depth information per sample and subcontig
echo "Step 2: Generating coverage depth table for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T
concoct_coverage_table.py "${SAMPLE_OUTDIR}/contigs_1_5K.bed" "$BAM_FILE" > "${SAMPLE_OUTDIR}/coverage_table.tsv"

# Step 3: run CONCOT binning
echo "Step 3: Running CONCOT binning for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T
concoct --composition_file "${SAMPLE_OUTDIR}/contigs_1_5K.fasta" \
    --coverage_file "${SAMPLE_OUTDIR}/coverage_table.tsv" \
    --basename "${SAMPLE_OUTDIR}/" \
    --threads 30

# Step 4: merge subcontig clusters back to original contigs
echo "Step 4: Merging subcontig clusters back to original contigs for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T
merge_cutup_clustering.py "${SAMPLE_OUTDIR}/clustering_gt1000.csv" > "${SAMPLE_OUTDIR}/clustering_merged.csv"

# Define bins output directory
BINSDIR="${SAMPLE_OUTDIR}/fasta_bins"
mkdir -p "${BINSDIR}"

# Step 5: extract bins as fasta files
echo "Step 5: Extracting bins as fasta files for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T
extract_fasta_bins.py "$CONTIG_FILE" "${SAMPLE_OUTDIR}/clustering_merged.csv" --output_path "${BINSDIR}"

echo "CONCOT binning completed for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T