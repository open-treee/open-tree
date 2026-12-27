export const photoFileTypes = 'image/jpeg,image/png,image/webp';

const photoTypes = new Set(photoFileTypes.split(','));

export const isPhoto = ({ file }) => photoTypes.has(file.type);

export const photoCount = (count) => `${count} ${count === 1 ? 'photo' : 'photos'}`;

export const photoFiles = {
  plural: 'photos',
  types: photoFileTypes,
  formats: 'JPEG, PNG or WebP.',
  isAccepted: isPhoto,
  count: photoCount,
  fill: (form, { file }, name) => form.set('photo', file, name),
};
