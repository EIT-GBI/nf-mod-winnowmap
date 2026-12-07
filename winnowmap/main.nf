process WINNOWMAP_WINNOWMAP {
    tag "${meta.id}"

    input:
    tuple val(meta), path(reads)
    tuple path(fasta), path(repetitive_kmers)

    output:
    tuple val(meta), path("${meta.id}.sorted.bam"), path("${meta.id}.sorted.bam.bai"), emit: bam

    script:
    def preset = meta.preset ?: 'map-ont'
    def platform = meta.platform ?: (preset in ['map-pb', 'map-pb-clr'] ? 'PACBIO' : 'OXFORD_NANOPORE')
    def args = task.ext.args ?: ''
    def bam = "${meta.id}.sorted.bam"
    """
    set -euo pipefail

    winnowmap -a \\
        -x "${preset}" \\
        ${args} \\
        -t ${task.cpus} \\
        -R "@RG\\tID:${meta.id}\\tSM:${meta.id}\\tPL:${platform}\\tLB:${meta.id}" \\
        -W "${repetitive_kmers}" \\
        "${fasta}" \\
        "${reads}" \\
        | samtools sort -o "${bam}"

    samtools index -@ ${task.cpus - 1} "${bam}"
    """

    stub:
    """
    touch "${meta.id}.sorted.bam" "${meta.id}.sorted.bam.bai"
    """
}
