enum AssistantReadStage { searching, reading, synthesizing }

class AssistantReadingProgress {
  const AssistantReadingProgress(this.stage, this.completed, this.total);
  final AssistantReadStage stage;
  final int completed, total;
}

class AssistantReadCoverage {
  const AssistantReadCoverage({
    required this.documentsSelected,
    required this.documentsRead,
    required this.chunksRead,
    this.chunksAvailable,
    required this.readCalls,
    required this.partial,
  });
  final int documentsSelected, documentsRead, chunksRead, readCalls;
  final int? chunksAvailable;
  final bool partial;
}
