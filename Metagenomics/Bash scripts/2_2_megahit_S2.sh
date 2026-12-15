#!/bin/bash

## Job name:
#SBATCH --job-name=MG_S2
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=7-00:00:00
## Other parameters:
#SBATCH --mem=500G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=30
#SBATCH --partition=bigmem
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_2_2_megahit_S2-%j.out

#### Job Instructions ####

# Set up the environment
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics"
TRIMDIR="${OUTDIR}/fastp"
PROCDIR="${OUTDIR}/megahit"
SITEDIR="${PROCDIR}/S2"
REPORTDIR="${OUTDIR}/reports"
# Create output directories if they do not exist
mkdir -p "${OUTDIR}"
mkdir -p "${REPORTDIR}"
mkdir -p "${PROCDIR}"
echo "Output directories created."

# Activate megahit module
module load MEGAHIT/1.2.9-GCCcore-13.3.0
echo "MEGAHIT module loaded."

# Get all trimmed fastq files
R1_FILES=(${TRIMDIR}/S2*_1_trimmed.fq.gz)
R2_FILES=(${TRIMDIR}/S2*_2_trimmed.fq.gz)

# Run megahit for co-assembly
echo "Running MEGAHIT for co-assembly for samples:"
# Show pairs of forward and reverse files
for i in "${!R1_FILES[@]}"; do
    echo "Pair $((i+1)): ${R1_FILES[i]} , ${R2_FILES[i]}"
done
date +%d\ %b\ %T

megahit \
    -1 $(IFS=, ; echo "${R1_FILES[*]}") \
    -2 $(IFS=, ; echo "${R2_FILES[*]}") \
    -o "${SITEDIR}" \
    --out-prefix "final" \
    --num-cpu-threads 30 \
    --min-contig-len 500 \
    --k-min 27 \
    --k-max 127 \
    --k-step 10

echo "Finished MEGAHIT co-assembly."
date +%d\ %b\ %T
