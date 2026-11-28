#!/bin/bash

#SBATCH --nodes=1
#SBATCH --mem=244G
#SBATCH --qos=bbdefault
#SBATCH --mail-type=ALL
#SBATCH --account=mannjp-mann-lab
#SBATCH --time=24:00:00

# HCC_19_redeposit_Run.sh
# 1. IVW METAL of the published cohort inputs
# 2. Corrected GWAS-SSF files for GCST90860789/90/91 (HCC_19_GWASCatalog_redeposit.R)
# 3. EUR/EAS MAGMA gene-level results

set -e

module purge
module load bluebear
module load bear-apps/2019b
module load Metal/2011-03-25-foss-2019b

BASE=/rds/projects/m/mannjp-mann-lab/HCC_GWAS
RD=${BASE}/GWASCatalog_redeposit

# ---- 1. IVW METAL (skipped if output exists) ----
OUT=${BASE}/METAL/METAL_output
if [ -s ${OUT}/METAL_all_IVW_1.tbl ] && [ -s ${OUT}/METAL_EUR_IVW_1.tbl ] && [ -s ${OUT}/METAL_EAS_IVW_1.tbl ]; then
  echo "IVW METAL output already present; skipping METAL"
else
  cd ${BASE}/METAL/METAL_input
  metal ${RD}/HCC_19_METAL_IVW_Script.txt > ${RD}/METAL_IVW.log 2>&1
fi

# ---- 2. GWAS-SSF files ----
module purge
module load bluebear
module load bear-apps/2024a
module load R/4.5.0-gfbf-2024a
export TMPDIR=${TMPDIR:-${RD}/tmp}
mkdir -p ${TMPDIR}
Rscript ${RD}/HCC_19_GWASCatalog_redeposit.R > ${RD}/redeposit.log 2>&1

# ---- 3. MAGMA gene-level results ----
cd ${BASE}/MAGMA
mkdir -p ${RD}/MAGMA
cp MAGMA_output/MAGMA_meta_EUR.genes.out MAGMA_output/MAGMA_meta_EAS.genes.out ${RD}/MAGMA/ 2>/dev/null || true
for c in MVP_EUR Finngen bcm UKBB decode intermountain Trepo KoGES BBJ CKBB TPMI; do
  cp ${c}.genes.out ${RD}/MAGMA/ 2>/dev/null || cp /rds/homes/m/mannjp/mannjp-mann-lab/HCC_GWAS/MAGMA/${c}.genes.out ${RD}/MAGMA/ 2>/dev/null || echo "missing ${c}.genes.out"
done
cd ${RD} && tar -czf HCC_MAGMA_gene_results_EUR_EAS.tar.gz MAGMA

md5sum ${RD}/*.tsv.gz ${RD}/*.tar.gz > ${RD}/md5sums.txt
