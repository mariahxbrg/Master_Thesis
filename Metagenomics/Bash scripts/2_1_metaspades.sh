#!/bin/bash

## Job name:
#SBATCH --job-name=MG_2_1_metaspades
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=5-00:00:00
## Other parameters:
#SBATCH --mem=600G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=30
#SBATCH --partition=bigmem
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_2_1_metaspades-%A_%a.out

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

# Load the required conda environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/SPADES-4.2.0
echo "SPADES-4.2.0 environment activated."

# Get sample base name from input
SAMPLE_BASENAME=$(basename "${SAMPLE}" _1_trimmed.fq.gz)

# Define paths
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics"
PROCDIR="${OUTDIR}/metaspades"
REPORTDIR="${OUTDIR}/reports"
# Create output directories if they do not exist
mkdir -p "${OUTDIR}"
mkdir -p "${PROCDIR}"
mkdir -p "${REPORTDIR}"
echo "Output directories created."

# Run metaspades for assembly
echo "Running metaspades for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

# Define forward and reverse read files
R1="${SAMPLE}"
R2="${R1/_1_trimmed.fq.gz/_2_trimmed.fq.gz}"
echo "Forward reads: ${R1}"
echo "Reverse reads: ${R2}"

spades.py \
    --meta \
    -1 "${R1}" \
    -2 "${R2}" \
    -o "${PROCDIR}/${SAMPLE_BASENAME}" \
    --threads 30 \
    --memory 590 \
    -k 21,55,99

echo "metaspades assembly completed for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T



