import PropTypes from 'prop-types';
import FaceCrop from './FaceCrop';
import { postPhotoForm } from './photoRequests';
import { useRequest } from './useRequest';

const tagPath = ({ photo_id: photoId, id }) => `/api/photos/${photoId}/tags/${id}`;

function PhotoSuggestions({ imageUrl, suggestions, onHighlight, onSigned, onRejected }) {
  const { isSaving, error, send } = useRequest();

  const confirm = ({ tag, face }) => send(async () => {
    onSigned(await postPhotoForm(`${tagPath(tag)}/matches`, { face_ids: [face.id] }));
    onHighlight(null);
  });

  const reject = ({ tag, face }) => send(async () => {
    await postPhotoForm(`${tagPath(tag)}/rejections`, { face_id: face.id });
    onHighlight(null);
    onRejected();
  });

  return (
    <>
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      <ul className="photo-panel-people photo-suggestions" aria-label="Suggestions">
        {suggestions.map((suggestion) => (
          <li
            key={suggestion.face.id}
            onPointerEnter={() => onHighlight(suggestion.face.id)}
            onPointerLeave={() => onHighlight(null)}
          >
            <FaceCrop url={imageUrl} frame={suggestion.face} />
            <span>Is this <strong>{suggestion.tag.name}</strong>?</span>
            <button type="button" className="import-modal-primary" disabled={isSaving} onClick={() => confirm(suggestion)}>Yes</button>
            <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={() => reject(suggestion)}>No</button>
          </li>
        ))}
      </ul>
    </>
  );
}

PhotoSuggestions.propTypes = {
  imageUrl: PropTypes.string.isRequired,
  suggestions: PropTypes.arrayOf(PropTypes.shape({
    face: PropTypes.shape({ id: PropTypes.number.isRequired }).isRequired,
    tag: PropTypes.shape({ id: PropTypes.number.isRequired, name: PropTypes.string.isRequired }).isRequired,
  })).isRequired,
  onHighlight: PropTypes.func.isRequired,
  onSigned: PropTypes.func.isRequired,
  onRejected: PropTypes.func.isRequired,
};

export default PhotoSuggestions;
