# nf-mod-winnowmap


Nextflow module for winnowmap. Used as a git submodule by pipelines.

Image: `ghcr.io/eit-gbi/nf-mod-winnowmap:latest`

## Processes

- `WINNOWMAP` — TODO: describe inputs/outputs

## Use as submodule
```bash
git submodule add https://github.com/eit-gbi/nf-mod-winnowmap.git modules/winnowmap
```

Then in your pipeline:
```
include { WINNOWMAP } from './modules/winnowmap/main.nf'
```
