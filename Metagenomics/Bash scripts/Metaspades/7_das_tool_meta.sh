#!/bin/bash

## Job name:
#SBATCH --job-name=MG_7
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
#SBATCH --out MG_7_DAS_Tool-%A_%a.out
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

CONTIG_FILE=$(head -n "${SLURM_ARRAY_TASK_ID}" "${ARRAYLIST}" | tail -n 1)
SAMPLE=$(basename "$(dirname "$CONTIG_FILE")")

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics"
C2BDIR="${OUTDIR}/contigs2bin"
PROCDIR="${OUTDIR}/DAS_Tool_meta"
REPORTDIR="${OUTDIR}/reports/binning"
# Create output directories if they do not exist
mkdir -p "${C2BDIR}"
mkdir -p "${PROCDIR}"
mkdir -p "${REPORTDIR}"

# Activate DAS Tool environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/DAS_TOOL-1.1.7
echo "Activated conda environment: DAS_TOOL-1.1.7"

# Step 1: Create contigs2bin input file for DAS Tool
echo "Creating contigs2bin input file for sample: ${SAMPLE}"
# Define path
C2BSAMPLEDIR="${C2BDIR}/${SAMPLE}"
mkdir -p "${C2BSAMPLEDIR}"

# Run Fasta_to_Contig2Bin.sh for CONCOT
Fasta_to_Contig2Bin.sh \
    -e fa \
    -i "${OUTDIR}/CONCOT_meta/${SAMPLE}/fasta_bins" > "${C2BSAMPLEDIR}/concot_contigs2bin.tsv"

# Run Fasta_to_Contig2Bin.sh for MaxBin2
Fasta_to_Contig2Bin.sh \
    -e fasta \
    -i "${OUTDIR}/MaxBin2_meta/${SAMPLE}" > "${C2BSAMPLEDIR}/maxbin2_contigs2bin.tsv"

# Run Fasta_to_Contig2Bin.sh for MetaBAT2 
Fasta_to_Contig2Bin.sh \
    -e fa \
    -i "${OUTDIR}/MetaBAT2_meta/${SAMPLE}" > "${C2BSAMPLEDIR}/metabat2_contigs2bin.tsv"

# Check if SemiBin2 is in .gz format and uncompress if necessary with gunzip
#SEMI_BIN2_DIR="${OUTDIR}/SemiBin2/${SAMPLE_BASENAME}/output_bins"
#FIRST_FILE=$(ls "${SEMI_BIN2_DIR}" | head -n 1)
#if [[ "${FIRST_FILE}" == *.gz ]]; then
#    echo "Uncompressing SemiBin2 bins for sample: ${SAMPLE}"
#    gunzip "${SEMI_BIN2_DIR}"/*.gz
#fi

# Run Fasta_to_Contig2Bin.sh for SemiBin2
#Fasta_to_Contig2Bin.sh \
#    -e fa \
#    -i "${SEMI_BIN2_DIR}" > "${C2BSAMPLEDIR}/semibin2_contigs2bin.tsv"

#echo "Contigs2bin input files created for sample: ${SAMPLE}"

# Step 2: Run DAS Tool for bin refinement
echo "Running DAS Tool for sample: ${SAMPLE}"

# Define DAS Tool sample output directory
SAMPLE_OUTDIR="${PROCDIR}/${SAMPLE}"
mkdir -p "${SAMPLE_OUTDIR}"

DAS_Tool \
    -i "${C2BSAMPLEDIR}/concot_contigs2bin.tsv,${C2BSAMPLEDIR}/maxbin2_contigs2bin.tsv,${C2BSAMPLEDIR}/metabat2_contigs2bin.tsv" \
    -l concot,maxbin2,metabat2 \
    -c "${CONTIG_FILE}" \
    -o "${SAMPLE_OUTDIR}/${SAMPLE}" \
    --search_engine diamond \
    --write_bins \
    --write_bin_evals \
    --write_unbinned \
    --threads 30

echo "DAS Tool completed for sample: ${SAMPLE}"
