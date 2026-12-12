#!/bin/bash

## Job name:
#SBATCH --job-name=MG_6_4
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=5-00:00:00
## Other parameters:
#SBATCH --mem=1000G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=30
#SBATCH --partition=bigmem
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_6_4_SemiBin2-%A_%a.out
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
FILTDIR="${OUTDIR}/bowtie2"
PROCDIR="${OUTDIR}/SemiBin2"
REPORTDIR="${OUTDIR}/reports/binning"
# Create output directories if they do not exist
mkdir -p "${PROCDIR}"
mkdir -p "${REPORTDIR}"

# Activate pixi environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh

# Get sample base name from contig file
SITE=$(basename "$(dirname "$CONTIG_FILE")")
# Define the bam file
BAM_FILE="${FILTDIR}/${SITE}_sorted.bam"

# Run SemiBin2 binning
echo "Running SemiBin2 for sample: ${SITE}"
date +%d\ %b\ %T

cd /cluster/projects/nn9864k/mhex/metagenomics/pixi

pixi run SemiBin2 single_easy_bin  \
    --environment soil \
    --input-fasta "${CONTIG_FILE}" \
    --input-bam "${BAM_FILE}" \
    --output "${PROCDIR}/${SITE}" \
    --tag-output "${SITE}" \
    --sequencing-type short_read \
    --threads 30 \
    --min-len 2500

echo "SemiBin2 binning completed for sample: ${SITE}"
date +%d\ %b\ %T