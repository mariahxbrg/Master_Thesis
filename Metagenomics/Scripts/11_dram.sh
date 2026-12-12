#!/bin/bash

## Job name:
#SBATCH --job-name=MG_11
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
#SBATCH --out MG_11_DRAM-%j.out
### Basic usage help for this script ###

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define the path to the input file
INPUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/DRep/dereplicated_genomes_high_medium"
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/DRAM"
GENOME_SUMMARY_DIR="${OUTDIR}/genome_summaries"

# Activate the mamba environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/dacal748/mamba_envs/DRAM-1.5.0
echo "DRAM environment activated."
date +%d\ %b\ %T

echo "Running DRAM annotation..."
# Run DRAM annotation
DRAM.py annotate \
    -i "${INPUTDIR}/*.fa" \
    -o "${OUTDIR}" \
    --threads 30
echo "DRAM annotation completed successfully."
date +%d\ %b\ %T

echo "Running DRAM distill..."
# Run DRAM distill
DRAM.py distill \
    -i "${OUTDIR}/annotations.tsv"  \
    -o "${GENOME_SUMMARY_DIR}" \
    --rrna_path "${OUTDIR}/rrnas.tsv" \
    --trna_path "${OUTDIR}/trnas.tsv"
echo "DRAM distill completed successfully."
date +%d\ %b\ %T

