include { WINNOWMAP_WINNOWMAP } from './winnowmap/main'

workflow WINNOWMAP {
    take:
    reads
    reference

    main:
    WINNOWMAP_WINNOWMAP(reads, reference)

    emit:
    bam = WINNOWMAP_WINNOWMAP.out.bam
}
