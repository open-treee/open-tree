export const likelyMatchDistance = 0.45;
export const possibleMatchDistance = 0.6;
export const matchLimit = 5;

export const faceDistance = (first, second) => Math.sqrt(
  first.reduce((sum, value, index) => sum + (value - second[index]) ** 2, 0),
);

export const rankMatches = (query, faces, limit = matchLimit, distanceLimit = possibleMatchDistance) => faces
  .filter((face) => face.descriptor)
  .map((face) => ({ ...face, distance: faceDistance(query, face.descriptor) }))
  .filter((face) => face.distance <= distanceLimit)
  .sort((first, second) => first.distance - second.distance)
  .slice(0, limit);

export const matchLabel = (distance) => (
  distance <= likelyMatchDistance ? 'Likely match' : 'Possible match'
);

export const facesToIndex = (faces) => faces.filter((face) => !face.indexed);
