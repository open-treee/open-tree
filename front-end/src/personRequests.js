import axios from './axiosConfig';

export const saveAvatar = async (personId, file) => {
  const form = new FormData();
  form.append('person[avatar]', file);
  const { data } = await axios.patch(`/api/people/${personId}`, form);
  return data;
};

export const deleteAvatar = (personId) => axios.delete(`/api/people/${personId}/avatar`);

export const mergeDuplicate = (personId, duplicateId, choices) => (
  axios.delete(`/api/people/${personId}/duplicates/${duplicateId}`, { data: { choices } })
);
