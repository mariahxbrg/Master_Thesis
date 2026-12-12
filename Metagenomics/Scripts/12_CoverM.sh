#!/bin/bash

## Job name:
#SBATCH --job-name=MG_12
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
#SBATCH --out MG_12_CoverM-%j.out
### Basic usage help for this script ###

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
FASTQDIR="/cluster/projects/nn9864k/mhex/metagenomics/fastp"
GENOMESDIR="/cluster/projects/nn9864k/mhex/metagenomics/DRep/dereplicated_genomes_high_medium"
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/CoverM"
# Create output directory if it does not exist
mkdir -p "${OUTDIR}"

# Define TMPDIR for CoverM
TMPDIR="/cluster/projects/nn9864k/mhex/tmp"
mkdir -p "$TMPDIR"
export TMPDIR

# Load mamba environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/CoverM-0.7.0
echo "CoverM environment activated."
date +%d\ %b\ %T

# Get list of forward and reverse reads
R1_READS=("${FASTQDIR}"/*_1_trimmed.fq.gz)
R2_READS=("${FASTQDIR}"/*_2_trimmed.fq.gz)

# Run CoverM to calculate coverage and relative abundance
echo "Running CoverM..."
coverm genome \
    -1 "${R1_READS[@]}" \
    -2 "${R2_READS[@]}" \
    --genome-fasta-directory "${GENOMESDIR}" \
    --genome-fasta-extension "fa" \
    --output-file "${OUTDIR}/coverm_genome_coverage.tsv" \
    --threads 30

echo "CoverM completed."
date +%d\ %b\ %T
