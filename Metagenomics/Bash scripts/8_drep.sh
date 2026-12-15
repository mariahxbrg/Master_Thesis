#!/bin/bash

## Job name:
#SBATCH --job-name=MG_8
#
## Wall time limit:
#SBATCH --time=7-00:00:00
#
## Project:
#SBATCH --account=nn9864k
## Other parameters:
#SBATCH --cpus-per-task 30
#SBATCH --mem=120G
#SBATCH --nodes 1
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out MG_8_DRep-%j.out

#### Job Instructions ####

# Set up the environment
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Load necessary modules
module load Miniforge3/24.1.2-0

# Load mamba environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/dacal748/mamba_envs/DREP-3.6.2
echo "Environment activated: DREP-3.6.2"

# Define the input directory and output directory
INPUT_DIR="/cluster/projects/nn9864k/mhex/metagenomics/DASTool_renamed"
OUTPUT_DIR="/cluster/projects/nn9864k/mhex/metagenomics/DRep"
# Create output directory if it doesn't exist
mkdir -p "${OUTPUT_DIR}"

echo "Running DREP..."
date +%T
# Run DREP
dRep dereplicate \
    "${OUTPUT_DIR}" \
    -p 30 \
    -g "${INPUT_DIR}"/*.fa \
    --S_algorithm fastANI \
    -sa 0.99
echo "DREP dereplication completed successfully."
date +%T