#!/bin/bash

## Job name:
#SBATCH --job-name=MG_6_3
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
#SBATCH --out MG_6_3_MetaBAT2-%A_%a.out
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
PROCDIR="${OUTDIR}/MetaBAT2_meta"
REPORTDIR="${OUTDIR}/reports/binning"
# Create output directories if they do not exist
mkdir -p "${PROCDIR}"
mkdir -p "${REPORTDIR}"

# Activate required modules
module load MetaBAT/2.17-GCC-12.3.0

# Get sample base name from contig file
SAMPLE_BASENAME=$(basename "$(dirname "$CONTIG_FILE")")
# Define the bam file
BAM_FILE="${FILTDIR}/${SAMPLE_BASENAME}_sorted.bam"

# Define sample output directory
SAMPLE_OUTDIR="${PROCDIR}/${SAMPLE_BASENAME}"
mkdir -p "${SAMPLE_OUTDIR}"

# Step 1: Generate depth file using jgi_summarize_bam_contig_depths
echo "Generating depth file for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

jgi_summarize_bam_contig_depths --outputDepth "${SAMPLE_OUTDIR}/depth.txt" "${BAM_FILE}"

# Run MetaBAT2
echo "Running MetaBAT2 for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

metabat2 -i "${CONTIG_FILE}" \
    -a "${SAMPLE_OUTDIR}/depth.txt" \
    -o "${SAMPLE_OUTDIR}/${SAMPLE_BASENAME}" \
    -t 30 \
    -m 1500 \
    --seed 12345

echo "MetaBAT2 binning completed for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T