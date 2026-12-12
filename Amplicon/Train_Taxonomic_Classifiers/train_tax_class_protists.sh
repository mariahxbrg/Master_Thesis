#!/bin/bash

## Job name:
#SBATCH --job-name=prot_train
#
## Wall time limit:
#SBATCH --time=5-00:00:00
#
## Project:
#SBATCH --account=nn9864k
## Other parameters:
#SBATCH --cpus-per-task 20
#SBATCH --mem=60G
#SBATCH --nodes 1
## Reserve space in local disk for faster computation
#SBATCH --gres=localscratch:100G
#SBATCH --out protist_train_tax_class-%A_%a.out

#### Job Instructions ####

# Set up the environment
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Load the required conda environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/QIIME2-AMPLICON-2024.10.26
echo "QIIME2-AMPLICON-2024.10.26 environment activated."

echo "Extract V4-V5 region from reference sequences..."
# Extract V4-V5 region from reference sequences
qiime feature-classifier extract-reads \
    --i-sequences /cluster/projects/nn9864k/shared/databases/QIIME2/pr2-5.1.0/pr2_5.1.0.seq.qza \
    --p-f-primer TTAAARVGYTCGTAGTYG \
    --p-r-primer CCGTCAATTHCTTYAART \
    --p-min-length 100 \
    --p-max-length 600 \
    --p-n-jobs 8 \
    --o-reads /cluster/projects/nn9864k/mhex/amplicon/classifiers/pr2-V4-V5-5.1.0.seq.qza

CLASSIFIER_DIR=/cluster/projects/nn9864k/mhex/amplicon/protist/classifiers
mkdir -p $CLASSIFIER_DIR

echo "Starting taxonomic classifier training for protist sequences..."
# Train taxonomic classifier for protist sequences
qiime feature-classifier fit-classifier-naive-bayes \
    --i-reference-reads /cluster/projects/nn9864k/mhex/amplicon/classifiers/pr2-V4-V5-5.1.0.seq.qza \
    --i-reference-taxonomy /cluster/projects/nn9864k/shared/databases/QIIME2/pr2-5.1.0/pr2_5.1.0.tax.qza \
    --o-classifier $CLASSIFIER_DIR/18S_V4V5_classifier.qza

echo "Taxonomic classifier training completed."