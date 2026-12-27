const pdfType = 'application/pdf';
const longestExtension = 4;

export const isPhoto = ({ content_type: contentType }) => contentType.startsWith('image/');

export const opensInBrowser = (item) => isPhoto(item) || item.content_type === pdfType;

export const fileTypeLabel = ({ filename }) => {
  const extension = filename.includes('.') ? filename.split('.').pop() : '';
  return extension && extension.length <= longestExtension ? extension.toUpperCase() : 'FILE';
};
