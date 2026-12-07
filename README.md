# nf-mod-winnowmap

Nextflow module for Winnowmap long-read alignment. The image builds Winnowmap 2.03 and Samtools 1.23.1 from pinned, checksummed sources on Debian 13. [Winnowmap source](https://github.com/marbl/Winnowmap)

Image `ghcr.io/eit-gbi/nf-mod-winnowmap:latest`

## Inputs and outputs

| Channel | Tuple | Description |
| --- | --- | --- |
| Reads | `tuple val(meta), path(reads)` | Sample metadata and one FASTQ or FASTA file, optionally gzip-compressed |
| Reference | `tuple path(fasta), path(repetitive_kmers)` | Reference FASTA and matching plain-text repetitive k-mer list |
| Output `bam` | `tuple val(meta), path(bam), path(bai)` | Coordinate-sorted BAM and BAI named `<id>.sorted.bam` and `<id>.sorted.bam.bai` |

`meta.id` supplies the output basename and the read group's `ID`, `SM` and `LB` fields. The default preset is `map-ont`. Set `meta.preset` to `map-pb` for PacBio HiFi. The read-group platform defaults to `PACBIO` for `map-pb` and `map-pb-clr`, and `OXFORD_NANOPORE` otherwise. Set `meta.platform` to override it.

Prepare the repetitive k-mer list once per reference with Meryl. Both `map-ont` and `map-pb` use 15-mers. Use the same k-mer size for counting and alignment if you change presets or override `-k`. [Winnowmap reference preparation](https://github.com/marbl/Winnowmap#usage)

```bash
meryl count k=15 output reference.meryl reference.fa
meryl print greater-than distinct=0.9998 reference.meryl > repetitive_k15.txt
```

## Use in a pipeline

```bash
git submodule add https://github.com/eit-gbi/nf-mod-winnowmap.git modules/winnowmap
```

Add to your pipeline's `nextflow.config` and enable your container runtime profile.

```groovy
includeConfig 'modules/winnowmap/conf/module.config'
```

In your pipeline, pass the reference as a value channel so the same FASTA and k-mer list can serve every sample.

```groovy
include { WINNOWMAP_WINNOWMAP } from './modules/winnowmap/winnowmap/main.nf'

workflow {
    reads = channel.of(
        tuple([id: 'sample1', preset: 'map-ont'], file('sample1.fastq.gz', checkIfExists: true))
    )
    reference = channel.value(tuple(
        file('reference.fa', checkIfExists: true),
        file('repetitive_k15.txt', checkIfExists: true)
    ))

    WINNOWMAP_WINNOWMAP(reads, reference)
    WINNOWMAP_WINNOWMAP.out.bam
}
```

The root `main.nf` also provides a `WINNOWMAP` workflow with the same inputs and output. Set `ext.args` for additional Winnowmap flags, such as `--secondary=no`, using a `withName` selector. For references that exceed Winnowmap's default index batch size, set `-I` large enough to keep the reference in one index part so it can emit a complete SAM header. The calling pipeline controls output publishing.

To use a local image, run `docker build -t nf-mod-winnowmap:local modules/winnowmap` from the pipeline root and add this override after `includeConfig`.

```groovy
process {
    withName: WINNOWMAP_WINNOWMAP {
        container = 'nf-mod-winnowmap:local'
    }
}
```
