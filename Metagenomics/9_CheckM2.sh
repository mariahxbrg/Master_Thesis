#!/bin/bash

## Job name:
#SBATCH --job-name=MG_9
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=5-00:00:00
## Other parameters:
#SBATCH --mem=300G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=30
#SBATCH --partition=bigmem
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_9_CheckM2-%j.out
### Basic usage help for this script ###

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
INPUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/DRep/dereplicated_genomes"
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/CheckM2"
# Create output directory if it does not exist
mkdir -p "${OUTDIR}"

# Activate the mamba environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/dacal748/mamba_envs/checkM2-1.1.0
echo "Conda environment activated: checkM2-1.1.0"
date +%d\ %b\ %T

# Run CheckM2
echo "Running CheckM2 on genomes in ${INPUTDIR}..."
date +%d\ %b\ %T

checkm2 predict \
    --threads 30 \
    --input ${INPUTDIR} \
    --output-directory ${OUTDIR} \
    --allmodels \
    -x fa

echo "CheckM2 analysis completed."
date +%d\ %b\ %T

