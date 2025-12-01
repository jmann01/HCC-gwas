#!/bin/bash

#SBATCH --nodes=2
#SBATCH --mem=244G
#SBATCH --qos=bbdefault
#SBATCH --mail-type=ALL
#SBATCH --account=mannjp-mann-lab
#SBATCH --time=100:00:00

set -e

# Number of threads
NCPU=5

# Load modules
module purge
module load bluebear

cd /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MR_MEGA

./MR-MEGA --pc 4 --qt -o mrmega_HCC_16Oct25_pc4
gzip /rds/projects/m/mannjp-mann-lab/HCC_GWAS/MR_MEGA/mrmega_HCC_16Oct25_pc4.result
