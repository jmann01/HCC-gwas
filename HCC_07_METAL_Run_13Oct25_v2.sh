#!/bin/bash

#SBATCH --nodes=2
#SBATCH --mem=244G
#SBATCH --qos=bbdefault
#SBATCH --mail-type=ALL
#SBATCH --account=mannjp-mann-lab
#SBATCH --time=100:00:00

set -e

module purge
module load bluebear
module load bear-apps/2019b
module load Metal/2011-03-25-foss-2019b


cd /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_input

metal /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/HCC_08_METAL_Script_13Oct25_v2.txt

# filter for >= 2 cohorts, then gzip
awk '{
  dir = $11;
  n=0;
  for(i=1;i<=length(dir);i++){
    if(substr(dir,i,1)!="?") n++;
  }
  if(n>1) print $0
}' /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_output/METAL_all_v21.tbl | gzip > /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_output/METAL_all_filt_v2.txt.gz


# filter for >= 2 cohorts, then gzip
awk '{
  dir = $11;
  n=0;
  for(i=1;i<=length(dir);i++){
    if(substr(dir,i,1)!="?") n++;
  }
  if(n>1) print $0
}' /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_output/METAL_EUR_v21.tbl | gzip > /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_output/METAL_EUR_filt_v2.txt.gz

# filter for >= 2 cohorts, then gzip
awk '{
  dir = $11;
  n=0;
  for(i=1;i<=length(dir);i++){
    if(substr(dir,i,1)!="?") n++;
  }
  if(n>1) print $0
}' /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_output/METAL_EAS_v21.tbl | gzip > /rds/projects/m/mannjp-mann-lab/HCC_GWAS/METAL/METAL_output/METAL_EAS_filt_v2.txt.gz