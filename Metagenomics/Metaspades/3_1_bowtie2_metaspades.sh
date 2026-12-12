#!/bin/bash

## Job name:
#SBATCH --job-name=MG_3_1
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=5-00:00:00
## Other parameters:
#SBATCH --mem=140G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=30
#SBATCH --partition=normal
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_3_1_bowtie2-%A_%a.out
### Basic usage help for this script ###

print_usage() {
        echo "Usage: sbatch --array=1-<arrayindex> $0 <arraylist>"
    }

if [ $# -lt 1 ]
        then
                print_usage
                exit 1
    fi

# Get input from array list and assembly type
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
PROCDIR="${OUTDIR}/bowtie2_meta"
INDEXDIR="${PROCDIR}/indexes"
REPORTDIR="${OUTDIR}/reports"
# Create output directories if they do not exist
mkdir -p "${PROCDIR}"
mkdir -p "${INDEXDIR}"
mkdir -p "${REPORTDIR}"
echo "Output directories created."

# Get sample base name from the directory where fasta is located
SAMPLE_BASENAME=$(basename "$(dirname "${SAMPLE}")")

# Define the forward and reverse reads paths
R1="${OUTDIR}/fastp/${SAMPLE_BASENAME}_1_trimmed.fq.gz"
R2="${OUTDIR}/fastp/${SAMPLE_BASENAME}_2_trimmed.fq.gz"

# # Load required module
module load Bowtie2/2.5.4-GCC-14.2.0
echo "Bowtie2 module loaded."

# Map reads back to contigs using Bowtie2
echo "Mapping reads back to contigs for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T

# Make Bowtie2 index
bowtie2-build "${SAMPLE}" "${INDEXDIR}/${SAMPLE_BASENAME}.index"
echo "Bowtie2 index built for sample: ${SAMPLE_BASENAME}"

# Run Bowtie2 alignment
# Map reads
bowtie2 -x "${INDEXDIR}/${SAMPLE_BASENAME}.index" \
    -1 "${R1}" \
    -2 "${R2}" \
    -S "${PROCDIR}/${SAMPLE_BASENAME}_mapped.sam" \
    --threads 30
echo "Bowtie2 mapping completed for sample: ${SAMPLE_BASENAME}"

# Load conda environment for samtools
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/SAMTOOLS-1.23
echo "SAMTOOLS-1.23 environment activated."

# Convert SAM to BAM and sort
samtools view -bS "${PROCDIR}/${SAMPLE_BASENAME}_mapped.sam" | samtools sort -o "${PROCDIR}/${SAMPLE_BASENAME}_sorted.bam"
samtools index "${PROCDIR}/${SAMPLE_BASENAME}_sorted.bam"
# Remove intermediate SAM file to save space
rm "${PROCDIR}/${SAMPLE_BASENAME}_mapped.sam"
echo "SAM to sorted BAM conversion completed for sample: ${SAMPLE_BASENAME}"

echo "Finished mapping reads for sample: ${SAMPLE_BASENAME}"
date +%d\ %b\ %T