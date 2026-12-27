import axios from './axiosConfig';

export async function postPhotoForm(path, form) {
  const { data } = await axios.post(path, form);
  return data;
}

export async function patchPhotoForm(path, form) {
  const { data } = await axios.patch(path, form);
  return data;
}

export async function deletePhotoResource(path) {
  await axios.delete(path);
}
