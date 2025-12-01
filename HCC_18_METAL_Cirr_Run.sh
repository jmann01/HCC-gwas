#!/bin/bash

#SBATCH --nodes=2
#SBATCH --mem=244G
#SBATCH --qos=bbdefault
#SBATCH --mail-type=ALL
#SBATCH --account=mannjp-mann-lab
#SBATCH --time=10:00:00

set -e

module purge
module load bluebear
module load bear-apps/2019b
module load Metal/2011-03-25-foss-2019b


cd /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_input

metal /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/HCC_18_METAL_Cirr_Script.txt

# gzip
gzip /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_output/METAL_cirr1.tbl > /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_output/METAL_cirr.txt.gz
