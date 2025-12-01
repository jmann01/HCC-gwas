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

cd /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA

MAGMA_BIN=./magma
INPUT_DIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_input
GENE_LOC=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/NCBI37.3.gene.loc
BFILE=/rds/homes/m/mannjp/mannjp-mann-lab/HCC_GWAS/MAGMA/g1000_amr

declare -A NMAP=(
  [MVP_AMR]=107087
)

for cohort in "${!NMAP[@]}"; do
  echo "=== Running MAGMA for $cohort (AMR panel) ==="
  $MAGMA_BIN --annotate \
    --snp-loc ${INPUT_DIR}/${cohort}.snplist \
    --gene-loc $GENE_LOC \
    --out ${cohort}

  $MAGMA_BIN \
    --bfile $BFILE \
    --pval ${INPUT_DIR}/${cohort}.input.txt N=${NMAP[$cohort]} \
    --gene-annot ${cohort}.genes.annot \
    --out ${cohort}
  echo "=== Finished $cohort ==="
  echo ""
done
