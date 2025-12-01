#!/bin/bash

#SBATCH --nodes=2
#SBATCH --mem=244G
#SBATCH --qos=bbdefault
#SBATCH --mail-type=ALL
#SBATCH --account=mannjp-mann-lab
#SBATCH --time=5:00:00

set -e

module purge
module load bluebear
module load bear-apps/2019b

# Base paths
RAW_DIR=~/mannjp-mann-lab/HCC_GWAS/HCC_data_raw/raw_processed
OUT_DIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_input

# Study names and corresponding N
declare -A Ns=(
  [AOU]=62559
  [MVP_EUR]=484820
  [MVP_AFR]=166079
  [MVP_AMR]=107087
  [KoGES]=7819
  [BBJ]=317191
  [Finngen]=166938
  [plco]=25669
  [bcm]=186269
  [CKBB]=113041
  [UKBB]=63579
  [decode]=69019
  [intermountain]=13769
  [Trepo]=146992
  [TPMI]=812033
)

# Loop through each study
for study in "${!Ns[@]}"; do
    N="${Ns[$study]}"
    RAW_FILE="${RAW_DIR}/${study}mun38.txt.gz"
    MRMEGA_FILE="${OUT_DIR}/${study}_MRMEGA.txt.gz"
    METAL_FILE="${OUT_DIR}/${study}_METAL_v2.txt"

    echo "Processing ${study} (N=${N})..."

    # Copy and unzip
    cp "${RAW_FILE}" "${MRMEGA_FILE}"
    gunzip -f "${MRMEGA_FILE}"

    # Get uncompressed name
    TXT_FILE="${OUT_DIR}/${study}_MRMEGA.txt"

    # Add N column
    awk -v N="$N" 'NR==1{print $0 "\tN"} NR>1{print $0 "\t"N}' "$TXT_FILE" > "$METAL_FILE"

    # Show first few lines
    head "$METAL_FILE"

    echo "Finished ${study}"
    echo
done




