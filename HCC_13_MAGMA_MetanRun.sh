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

# Define directories
MAGMA_BIN=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/magma
OUT_DIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output

cd /rds/homes/m/mannjp/mannjp-mann-lab/HCC_GWAS/MAGMA

##############################
# 1️⃣  Meta-analysis: ALL cohorts
##############################
$MAGMA_BIN \
  --meta \
  genes=AOU.genes.out,MVP_EUR.genes.out,MVP_AFR.genes.out,MVP_AMR.genes.out,KoGES.genes.out,BBJ.genes.out,Finngen.genes.out,plco.genes.out,bcm.genes.out,CKBB.genes.out,UKBB.genes.out,decode.genes.out,intermountain.genes.out,Trepo.genes.out,TPMI.genes.out \
  --out /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_ALL



##############################
# 2️⃣  Meta-analysis: EUR cohorts
##############################
$MAGMA_BIN \
  --meta \
  genes=MVP_EUR.genes.out,Finngen.genes.out,bcm.genes.out,UKBB.genes.out,decode.genes.out,intermountain.genes.out,Trepo.genes.out \
  --out /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_EUR

##############################
# 3️⃣  Meta-analysis: EAS cohorts
##############################
$MAGMA_BIN \
  --meta \
  genes=KoGES.genes.out,BBJ.genes.out,CKBB.genes.out,TPMI.genes.out \
  --out /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_EAS

echo "✅ MAGMA meta-analyses complete!"

## update with gene set analysis

## try metan gene set a different way
$MAGMA_BIN \
  --meta \
raw=AOU.genes.raw,MVP_EUR.genes.raw,MVP_AFR.genes.raw,MVP_AMR.genes.raw,KoGES.genes.raw,BBJ.genes.raw,Finngen.genes.raw,plco.genes.raw,bcm.genes.raw,CKBB.genes.raw,UKBB.genes.raw,decode.genes.raw,intermountain.genes.raw,Trepo.genes.raw,TPMI.genes.raw \
  --out /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_ALL_v2

## run through all gene sets
MAGMA_BIN=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/magma
GENESET=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/msigdb_v2025.1.Hs_GMTs/msigdb.v2025.1.Hs.entrez.gmt
OUTDIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output
RAWDIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA

$MAGMA_BIN \
            --gene-results /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_ALL_v2.genes.raw \
            --set-annot "$GENESET" \
            --out "${OUTDIR}/MAGMA_sets_all"


## EUR GENE SETS
$MAGMA_BIN \
  --meta \
raw=AOU.genes.raw,MVP_EUR.genes.raw,Finngen.genes.raw,plco.genes.raw,bcm.genes.raw,UKBB.genes.raw,decode.genes.raw,intermountain.genes.raw,Trepo.genes.raw \
  --out /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_EUR_v2

## run through EUR gene sets
MAGMA_BIN=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/magma
GENESET=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/msigdb_v2025.1.Hs_GMTs/msigdb.v2025.1.Hs.entrez.gmt
OUTDIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output
RAWDIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA

$MAGMA_BIN \
            --gene-results /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_EUR_v2.genes.raw \
            --set-annot "$GENESET" \
            --out "${OUTDIR}/MAGMA_sets_EUR"

## EAS GENE SETS
$MAGMA_BIN \
  --meta \
raw=KoGES.genes.raw,BBJ.genes.raw,CKBB.genes.raw,TPMI.genes.raw \
  --out /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_EAS_v2

## run through EAS gene sets
MAGMA_BIN=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/magma
GENESET=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/msigdb_v2025.1.Hs_GMTs/msigdb.v2025.1.Hs.entrez.gmt
OUTDIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output
RAWDIR=/rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA

$MAGMA_BIN \
            --gene-results /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MAGMA/MAGMA_output/MAGMA_meta_EAS_v2.genes.raw \
            --set-annot "$GENESET" \
            --out "${OUTDIR}/MAGMA_sets_EAS"




