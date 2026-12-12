#!/bin/bash

## Job name:
#SBATCH --job-name=MG_6_2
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
#SBATCH --out MG_6_2_MaxBin2-%A_%a.out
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
PROCDIR="${OUTDIR}/MaxBin2_meta"
REPORTDIR="${OUTDIR}/reports/binning"
# Create output directories if they do not exist
mkdir -p "${PROCDIR}"
mkdir -p "${REPORTDIR}"

# Load required modules
module load BBMap/39.19-GCC-12.3.0
module load SAMtools/1.18-GCC-12.3.0

# Load conda environment for MaxBin2
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/coverM
echo "CoverM environment activated."

# Get sample base name from the directory where fasta is located
SAMPLE_BASENAME=$(basename "$(dirname "$CONTIG_FILE")")
# Define the bam file
BAM_FILE="${FILTDIR}/${SAMPLE_BASENAME}_sorted.bam"
# Define sample output directory
SAMPLE_OUTDIR="${PROCDIR}/${SAMPLE_BASENAME}"
mkdir -p "${SAMPLE_OUTDIR}"

# Produce abundance file from bam file with coverM
echo "Generating abundance file for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

coverm contig \
    --bam-files "${BAM_FILE}" \
    --methods mean \
    --threads 30 \
    --output-file "${SAMPLE_OUTDIR}/abundance.txt"

# Switch from CoverM environment to MaxBin2 environment
conda deactivate
conda activate /cluster/projects/nn9864k/shared/condaenvironments/MaxBin2
echo "MaxBin2 environment activated."

# Run MaxBin2
echo "Running MaxBin2 for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

run_MaxBin.pl \
    -contig "${CONTIG_FILE}" \
    -abund "${SAMPLE_OUTDIR}/abundance.txt" \
    -out "${SAMPLE_OUTDIR}/${SAMPLE_BASENAME}"\
    -min_contig_length 1500 \
    -thread 30

echo "MaxBin2 binning completed for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T