import { folderPath } from './fileEntries.js';

const pdfType = 'application/pdf';
const longestExtension = 4;
const extensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'txt', 'csv', 'xls', 'xlsx', 'doc', 'docx'];

const extensionOf = (filename) => (filename.includes('.') ? filename.split('.').pop() : '');

export const documentTypes = extensions.map((extension) => `.${extension}`).join(',');
export const documentFormats = 'PDF, JPEG, PNG, WebP, TXT, CSV, Excel or Word, up to 100 MB.';

export const documentCount = (count) => `${count} ${count === 1 ? 'document' : 'documents'}`;

export const documentFiles = {
  plural: 'documents',
  types: documentTypes,
  formats: 'PDF, JPEG, PNG, WebP, TXT, CSV, Excel or Word, up to 100 MB each.',
  isAccepted: ({ file }) => extensions.includes(extensionOf(file.name).toLowerCase()),
  count: documentCount,
  fill: (form, entry, name) => {
    form.set('document[file]', entry.file, name);
    form.set('document[folder]', folderPath(entry));
  },
};

export const isPhoto = ({ content_type: contentType }) => contentType.startsWith('image/');

export const opensInBrowser = (item) => isPhoto(item) || item.content_type === pdfType;

export const isReadable = ({ content_type: contentType }) => contentType === pdfType || contentType.startsWith('text/');

export const fileTypeLabel = ({ filename }) => {
  const extension = extensionOf(filename);
  return extension && extension.length <= longestExtension ? extension.toUpperCase() : 'FILE';
};
