#!/bin/bash

## Job name:
#SBATCH --job-name=qiime2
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
#SBATCH --out fung_qiime2-%A_%a.out

#### Job Instructions ####

# Set up the environment
set -o errexit  # Exit the script on any error
set -o nounset  # Treat any unset variables as an error
module --quiet purge  # Reset the modules to the system default

# Load the required conda environment
source /cluster/software/Miniforge3/24.1.2-0/etc/profile.d/conda.sh
conda activate /cluster/projects/nn9864k/shared/condaenvironments/QIIME2-AMPLICON-2024.10.26
echo "QIIME2-AMPLICON-2024.10.26 environment activated."

# Define input and output directories
INPUT_DIR="/cluster/projects/nn9864k/mhex"
CLASSIFIER_PATH="/cluster/projects/nn9864k/mhex/amplicon/fungus/classifiers/ITS2_FUNGI_gITS7F-ITS4R_classifier.qza"
OUTPUT_DIR="/cluster/projects/nn9864k/mhex/amplicon/fungus/qiime2"
DATABASE_PATH="/cluster/projects/nn9864k/shared/databases/QIIME2/unite-2025-02-19"
mkdir -p "$OUTPUT_DIR"
echo "Output directory created at $OUTPUT_DIR."

# Import the data into QIIME2
qiime tools import \
    --type 'SampleData[PairedEndSequencesWithQuality]' \
    --input-path "$INPUT_DIR/amplicon/fungus/fungus_manifest.tsv" \
    --input-format PairedEndFastqManifestPhred33V2 \
    --output-path "$OUTPUT_DIR/paired-end-demux.qza"
echo "Data imported into QIIME2."

# Import the metadata
qiime metadata tabulate \
    --m-input-file "$INPUT_DIR/rawdata/sample-metadata.tsv" \
    --o-visualization "$OUTPUT_DIR/sample-metadata.qzv"
echo "Metadata imported into QIIME2."

# Summarize the imported data (Creates visualization for quality assessment)
qiime demux summarize \
    --i-data "$OUTPUT_DIR/paired-end-demux.qza" \
    --o-visualization "$OUTPUT_DIR/paired-end-demux.qzv"
echo "Data summarized."

# Run DADA2 for ASV construction skipping quality filtering
qiime dada2 denoise-paired \
    --i-demultiplexed-seqs "$OUTPUT_DIR/paired-end-demux.qza" \
    --p-trim-left-f 0 \
    --p-trim-left-r 0 \
    --p-trunc-len-f 0 \
    --p-trunc-len-r 0 \
    --o-table "$OUTPUT_DIR/asv-table.qza" \
    --o-representative-sequences "$OUTPUT_DIR/asv-seqs.qza" \
    --o-denoising-stats "$OUTPUT_DIR/denoising-stats.qza" \
    --o-base-transition-stats "$OUTPUT_DIR/base-transition-stats.qza" \
    --p-n-threads 20
echo "DADA2 denoising completed."

# Summarize ASV table
qiime feature-table summarize \
    --i-table "$OUTPUT_DIR/asv-table.qza" \
    --o-visualization "$OUTPUT_DIR/asv-table.qzv" \
    --m-sample-metadata-file "$INPUT_DIR/rawdata/sample-metadata.tsv"
echo "ASV table summarized."

# Taxonomic classification using a pre-trained classifier
qiime feature-classifier classify-sklearn \
    --i-classifier "$CLASSIFIER_PATH" \
    --i-reads "$OUTPUT_DIR/asv-seqs.qza" \
    --o-classification "$OUTPUT_DIR/asv-taxonomy.qza" \
    --p-n-jobs 20
echo "Taxonomic classification completed."

# Taxonomic classification using a BLAST+ consensus taxonomy classifier
qiime feature-classifier classify-consensus-blast \
    --i-query "$OUTPUT_DIR/asv-seqs.qza" \
    --i-reference-taxonomy "$DATABASE_PATH/unite-2025-02-19-tax.qza" \
    --i-reference-reads "$DATABASE_PATH/unite-2025-02-19-seqs.qza" \
    --o-classification "$OUTPUT_DIR/asv-taxonomy-blast.qza" \
    --o-search-results "$OUTPUT_DIR/asv-taxonomy-blast-top-hits.qza" \
    --p-perc-identity 0.90 \
    --p-query-cov 0.80 \
    --p-maxaccepts 10 \
    --p-min-consensus 0.51 \
    --p-num-threads 20
echo "BLAST+ consensus taxonomy classification completed."

# Visualize taxonomy with barplots
qiime taxa barplot \
    --i-table "$OUTPUT_DIR/asv-table.qza" \
    --i-taxonomy "$OUTPUT_DIR/asv-taxonomy.qza" \
    --m-metadata-file "$INPUT_DIR/rawdata/sample-metadata.tsv" \
    --o-visualization "$OUTPUT_DIR/asv-taxonomy-barplots.qzv"
echo "Taxonomy visualized."
# Visualize taxonomy with barplots from BLAST+ classification
qiime taxa barplot \
    --i-table "$OUTPUT_DIR/asv-table.qza" \
    --i-taxonomy "$OUTPUT_DIR/asv-taxonomy-blast.qza" \
    --m-metadata-file "$INPUT_DIR/rawdata/sample-metadata.tsv" \
    --o-visualization "$OUTPUT_DIR/asv-taxonomy-barplots-blast.qzv"
echo "Taxonomy visualized."

# Build a phylogenetic tree
qiime phylogeny align-to-tree-mafft-fasttree \
    --i-sequences "$OUTPUT_DIR/asv-seqs.qza" \
    --o-alignment "$OUTPUT_DIR/asv-seqs-aligned.qza" \
    --o-masked-alignment "$OUTPUT_DIR/asv-seqs-aligned-masked.qza" \
    --o-tree "$OUTPUT_DIR/asv-seqs-tree.qza" \
    --o-rooted-tree "$OUTPUT_DIR/asv-seqs-rooted-tree.qza"
echo "Phylogenetic tree constructed."

rm -rf "$OUTPUT_DIR/diversity-metrics"

# Diversity analyses
qiime diversity core-metrics-phylogenetic \
    --i-phylogeny "$OUTPUT_DIR/asv-seqs-rooted-tree.qza" \
    --i-table "$OUTPUT_DIR/asv-table.qza" \
    --p-sampling-depth 13606 \
    --m-metadata-file "$INPUT_DIR/rawdata/sample-metadata.tsv" \
    --output-dir "$OUTPUT_DIR/diversity-metrics"
echo "Diversity analyses completed."

echo "QIIME2 fungus analysis pipeline completed successfully."