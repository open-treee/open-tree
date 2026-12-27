const pdfType = 'application/pdf';
const longestExtension = 4;

export const documentTypes = 'application/pdf,image/jpeg,image/png,image/webp,.txt,.csv,.xls,.xlsx,.doc,.docx';
export const documentFormats = 'PDF, JPEG, PNG, WebP, TXT, CSV, Excel or Word, up to 100 MB.';

export const isPhoto = ({ content_type: contentType }) => contentType.startsWith('image/');

export const opensInBrowser = (item) => isPhoto(item) || item.content_type === pdfType;

export const fileTypeLabel = ({ filename }) => {
  const extension = filename.includes('.') ? filename.split('.').pop() : '';
  return extension && extension.length <= longestExtension ? extension.toUpperCase() : 'FILE';
};
