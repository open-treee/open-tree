export const mediaKinds = [
  {
    kind: 'video',
    label: 'Video',
    noun: 'video',
    accept: 'video/mp4,video/quicktime,video/webm,.m4v',
    formats: 'MP4, MOV or WebM, up to 100 MB.',
    bodyLabel: 'Description',
    empty: 'No videos yet.',
  },
  {
    kind: 'text',
    label: 'Text',
    noun: 'text',
    bodyLabel: 'Text',
    empty: 'No texts yet. Keep memories, letters or a life story here.',
  },
  {
    kind: 'audio',
    label: 'Audio',
    noun: 'audio',
    accept: 'audio/*,.m4a,.opus',
    formats: 'MP3, M4A, AAC, WAV, OGG, WebM or FLAC, up to 100 MB.',
    bodyLabel: 'Description',
    empty: 'No recordings yet.',
  },
  {
    kind: 'document',
    label: 'Documents',
    noun: 'document',
    accept: 'application/pdf,image/jpeg,image/png,image/webp,.txt,.csv,.xls,.xlsx,.doc,.docx',
    formats: 'PDF, JPEG, PNG, WebP, TXT, CSV, Excel or Word, up to 100 MB.',
    bodyLabel: 'Description',
    empty: 'No documents yet. Keep certificates, letters, scans or tables here.',
  },
];

export const withSavedItem = (items, saved) => (
  items.some(({ id }) => id === saved.id)
    ? items.map((item) => (item.id === saved.id ? saved : item))
    : [saved, ...items]
);
