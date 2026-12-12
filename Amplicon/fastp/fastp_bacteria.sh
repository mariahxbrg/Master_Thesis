#!/bin/bash

## Job name:
#SBATCH --job-name=Fastp
#
## Wall time limit:
#SBATCH --time=5-00:00:00
#
## Project (Leave as it is):
#SBATCH --account=nn9864k
## Other parameters:
#SBATCH --cpus-per-task 20
#SBATCH --mem=60G
#SBATCH --nodes 1
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out bacteria_fastp-%A_%a.out

#### Job Instructions ####

# Set up the environment
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Load the required conda environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/FASTP-1.0.1
echo "FASTP-1.0.1 environment activated."

# Define the path to raw data
RAW_PATH="/cluster/projects/nn9864k/mhex/rawdata/bacteria"

# Define the output directory
OUTPUT_DIR="/cluster/projects/nn9864k/mhex/amplicon/bacteria/fastp"
mkdir -p "$OUTPUT_DIR"

# Iterate over each pair of fastq files and run fastp
for R1 in "${RAW_PATH}"/*_1.fastq.gz; do
    R2="${R1/_1.fastq.gz/_2.fastq.gz}"
    SAMPLE_NAME=$(basename "$R1" | sed -E 's/^(.*)_1\.fastq\.gz$/\1/')
    echo "Processing sample: $SAMPLE_NAME"

    # Run fastp
    fastp \
        --in1 "$R1" \
        --in2 "$R2" \
        --out1 "${OUTPUT_DIR}/${SAMPLE_NAME}_1_trimmed.fastq.gz" \
        --out2 "${OUTPUT_DIR}/${SAMPLE_NAME}_2_trimmed.fastq.gz" \
        --thread 15 \
        --qualified_quality_phred 25 \
        --length_required 150 \
        --detect_adapter_for_pe \
        --html "${OUTPUT_DIR}/${SAMPLE_NAME}_report.html" \
        --json "${OUTPUT_DIR}/${SAMPLE_NAME}_report.json"

    echo "Finished processing sample: $SAMPLE_NAME"
done
echo "All samples have been processed."