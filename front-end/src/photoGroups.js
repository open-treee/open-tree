import axios from './axiosConfig';

export const loadPhotoGroups = async (basePath, { withTagged = true, signal } = {}) => {
  const photoPath = `${basePath}/photos`;
  const albumPath = `${basePath}/albums`;
  const load = async (path) => (await axios.get(path, { signal })).data;
  const [photos, albums, tagged] = await Promise.all([
    load(photoPath), load(albumPath), withTagged ? load(`${basePath}/tagged_photos`) : [],
  ]);
  return [
    { key: 'photos', title: 'Photos', photos, path: photoPath },
    ...albums.map((album) => ({ ...album, key: `album-${album.id}`, albumId: album.id, path: `${albumPath}/${album.id}/photos` })),
    { key: 'tagged', title: 'Also appears in', photos: tagged },
  ];
};
