#!/bin/bash

## Job name:
#SBATCH --job-name=MG_3_2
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
#SBATCH --out MG_3_2_bowtie2-%A_%a.out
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
TRIMDIR="${OUTDIR}/fastp"
PROCDIR="${OUTDIR}/bowtie2"
INDEXDIR="${PROCDIR}/indexes"
REPORTDIR="${OUTDIR}/reports"
# Create output directories if they do not exist
mkdir -p "${PROCDIR}"
mkdir -p "${INDEXDIR}"
mkdir -p "${REPORTDIR}"
echo "Output directories created."

# Get sample base name from the directory where fasta is located
SITE=$(basename "$(dirname "${SAMPLE}")")

# Recover list of forward and reverse fasta paths used in megahit co-assembly based on site
if [ "${SITE}" == "S1" ]; then
    R1_FILES=(${TRIMDIR}/S1*_1_trimmed.fq.gz)
    R2_FILES=(${TRIMDIR}/S1*_2_trimmed.fq.gz)
elif [ "${SITE}" == "S2" ]; then
    R1_FILES=(${TRIMDIR}/S2*_1_trimmed.fq.gz)
    R2_FILES=(${TRIMDIR}/S2*_2_trimmed.fq.gz)
else
    echo "Error: Unknown site '${SITE}'. Valid options are 'S1' or 'S2'."
    exit 1
fi

# Load required module
module load Bowtie2/2.5.4-GCC-14.2.0
echo "Bowtie2 module loaded."
# Map reads back to contigs using Bowtie2
echo "Mapping reads back to contigs for site ${SITE} which include files:"
# Show pairs of forward and reverse files
for i in "${!R1_FILES[@]}"; do
    echo "Pair $((i+1)): ${R1_FILES[i]} , ${R2_FILES[i]}"
done
date +%d\ %b\ %T

# # Make Bowtie2 index
bowtie2-build "${SAMPLE}" "${INDEXDIR}/${SITE}.index"
echo "Bowtie2 index built for samples from site: ${SITE}"

# Run Bowtie2 alignment
# Map reads
bowtie2 -x "${INDEXDIR}/${SITE}.index" \
    -1 $(IFS=, ; echo "${R1_FILES[*]}") \
    -2 $(IFS=, ; echo "${R2_FILES[*]}") \
    -S "${PROCDIR}/${SITE}_mapped.sam" \
    --threads 30
echo "Bowtie2 mapping completed for samples from site: ${SITE}"

# Load conda environment for samtools
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/SAMTOOLS-1.23
echo "SAMTOOLS-1.23 environment activated."

# Convert SAM to BAM and sort
samtools view -bS "${PROCDIR}/${SITE}_mapped.sam" | samtools sort -o "${PROCDIR}/${SITE}_sorted.bam"
samtools index "${PROCDIR}/${SITE}_sorted.bam"
# Remove intermediate SAM file to save space
rm "${PROCDIR}/${SITE}_mapped.sam"
echo "SAM to sorted BAM conversion completed for samples from site: ${SITE}"
echo "Finished mapping reads for samples from site: ${SITE}"
date +%d\ %b\ %T