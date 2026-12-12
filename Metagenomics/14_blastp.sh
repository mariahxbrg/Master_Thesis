#!/bin/bash

## Job name:
#SBATCH --job-name=MG_14_blastp
## Project account:
#SBATCH --account=nn9864k
#
## Wall time limit:
#SBATCH --time=10:00:00
## Other parameters:
#SBATCH --mem=50G  
#SBATCH --nodes=1 
#SBATCH --cpus-per-task=10
#SBATCH --partition=normal
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
## File to which standard output will be written, including job information
#SBATCH --out blastp-%j.out

## Set up job environment:
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Define paths
proteins="/cluster/projects/nn9864k/mhex/metagenomics/DRAM/genes.faa"
DB="/cluster/projects/nn9864k/mhex/rawdata/plasticDB/plasticDB.fasta"
OUTDIR="/cluster/projects/nn9864k/mhex/metagenomics/blastp"
# Create output directories if they do not exist
mkdir -p "${OUTDIR}"
echo "Output directories created."

# Load the required conda environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/dacal748/mamba_envs/BLAST-2.17.0
echo "blast environment activated."

# Create a local blast database from plastic FASTA file
makeblastdb -in ${DB} -dbtype prot -out ${OUTDIR}/target_protein_db

# Run BLASTP for protein queries
blastp \
    -query "$proteins" \
    -db "${OUTDIR}/target_protein_db" \
    -evalue 1e-5 \
    -outfmt "6 stitle qseqid sseqid pident qcovs length mismatch gapopen qstart qend sstart send evalue bitscore" \
    -out "${OUTDIR}/proteins_blastp.tsv" \
    -num_threads 10

echo "All BLAST searches completed."
