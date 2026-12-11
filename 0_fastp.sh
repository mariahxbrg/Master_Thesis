#!/bin/bash

## Job name:
#SBATCH --job-name=MG_0_fastp
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=10:00:00
## Other parameters:
#SBATCH --mem=50G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=10
#SBATCH --partition=normal
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_0_fastp-%A_%a.out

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

SAMPLE=$(head -n "${SLURM_ARRAY_TASK_ID}" "${ARRAYLIST}" | tail -n 1)

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics"
PROCDIR="${OUTDIR}/fastp"
REPORTDIR="${OUTDIR}/reports"
# Create output directories if they do not exist
mkdir -p "${OUTDIR}"
mkdir -p "${PROCDIR}"
mkdir -p "${REPORTDIR}"
echo "Output directories created."

# Load the required conda environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/FASTP-1.0.1
echo "FASTP-1.0.1 environment activated."

# Get sample base name from input
SAMPLE_BASENAME=$(basename "${SAMPLE}" _1.fq.gz)

# Run fastp for quality trimming
echo "Running fastp for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

# Define forward and reverse read files
R1="${SAMPLE}"
R2="${R1/_1.fq.gz/_2.fq.gz}"

fastp \
    --in1 "${R1}" \
    --in2 "${R2}" \
    --out1 "${PROCDIR}/${SAMPLE_BASENAME}_1_trimmed.fq.gz" \
    --out2 "${PROCDIR}/${SAMPLE_BASENAME}_2_trimmed.fq.gz" \
    --thread 10 \
    --qualified_quality_phred 25 \
    --length_required 100 \
    --detect_adapter_for_pe \
    --html "${REPORTDIR}/${SAMPLE_BASENAME}_fastp_report.html" \
    --json "${REPORTDIR}/${SAMPLE_BASENAME}_fastp_report.json"

echo "Finished processing sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

# Deactivate conda environment
conda deactivate
echo "Conda environment deactivated."