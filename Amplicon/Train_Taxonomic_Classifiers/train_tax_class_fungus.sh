#!/bin/bash

## Job name:
#SBATCH --job-name=fung_train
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
#SBATCH --out fungus_train_tax_class-%A_%a.out

#### Job Instructions ####

# Set up the environment
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Load the required conda environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/QIIME2-AMPLICON-2024.10.26
echo "QIIME2-AMPLICON-2024.10.26 environment activated."

echo "Extract gITS7F-ITS4Rregion from reference sequences..."
# Extract gITS7F-ITS4R region from reference sequences
qiime feature-classifier extract-reads \
    --i-sequences /cluster/projects/nn9864k/shared/databases/QIIME2/unite-2025-02-19/unite-2025-02-19-seqs.qza \
    --p-f-primer GTGARTCATCGARTCTTTG \
    --p-r-primer TCCTCCGCTTATTGATATGC \
    --p-min-length 100 \
    --p-max-length 600 \
    --p-n-jobs 20 \
    --o-reads /cluster/projects/nn9864k/mhex/amplicon/classifiers/unite-gITS7F-ITS4R-2025-02-19-seqs.qza

CLASSIFIER_DIR=/cluster/projects/nn9864k/mhex/amplicon/fungus/classifiers
mkdir -p $CLASSIFIER_DIR

echo "Starting taxonomic classifier training for fungal ITS2 sequences..."
# Train taxonomic classifier for fungal ITS2 sequences
qiime feature-classifier fit-classifier-naive-bayes \
    --i-reference-reads /cluster/projects/nn9864k/mhex/amplicon/classifiers/unite-gITS7F-ITS4R-2025-02-19-seqs.qza \
    --i-reference-taxonomy /cluster/projects/nn9864k/shared/databases/QIIME2/unite-2025-02-19/unite-2025-02-19-tax.qza \
    --o-classifier $CLASSIFIER_DIR/ITS2_FUNGI_gITS7F-ITS4R_classifier.qza

echo "Taxonomic classifier training completed."