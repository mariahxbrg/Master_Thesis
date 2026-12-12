#!/bin/bash

## Job name:
#SBATCH --job-name=MG_10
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
#SBATCH --out MG_10_GTDBTK-%j.out
### Basic usage help for this script ###

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
INPUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/DRep/dereplicated_genomes_high_medium"
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/GTDBTK"
DATABASE_DIR="/cluster/projects/nn9864k/shared/databases/GTDBTK_release_226"
# Create output directory if it does not exist
mkdir -p "${OUTDIR}"

# Load mamba environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/GTDBTK-2.4.0
echo "GTDB-Tk environment activated."
date +%d\ %b\ %T

echo "Running GTDB-Tk classification..."
# Run GTDB-Tk classify_wf
gtdbtk classify_wf \
    --genome_dir "${INPUTDIR}" \
    --out_dir "${OUTDIR}" \
    --cpus 30 \
    --skip_ani_screen \
    --extension fa

echo "GTDB-Tk classification completed successfully."
date +%d\ %b\ %T

# Define the input directory and output directory
INPUT_FILE="${OUTDIR}/align/gtdbtk.bac120.user_msa.fasta.gz"

echo "Running GTDB-Tk infer..."
date +%d\ %b\ %T
# Run GTDB-Tk infer
gtdbtk infer \
    --msa_file "${INPUT_FILE}" \
    --out_dir "${OUTDIR}" \
    --cpus 30

echo "GTDB-Tk infer completed successfully."
date +%d\ %b\ %T
