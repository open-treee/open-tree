import { useRef } from 'react';
import PropTypes from 'prop-types';
import { photoCount, photoFileTypes, pickedFiles } from './photoFiles';

const shownFailures = 5;
const pasteKeys = /Mac|iP(hone|ad)/.test(navigator.platform) ? '⌘V' : 'Ctrl+V';

function PhotoPicker({ upload }) {
  const photosInput = useRef(null);
  const folderInput = useRef(null);
  const { photos, skipped, progress, result, readError, isUploading } = upload;
  const hiddenFailures = result.failures.length - shownFailures;

  const pick = ({ target }) => {
    upload.add(pickedFiles(target.files));
    target.value = '';
  };

  return (
    <>
      <div className="photo-picker">
        <p>Drop photos or folders here, or paste copied photos with {pasteKeys}</p>
        <div className="photo-picker-actions">
          <button type="button" className="import-modal-secondary" disabled={isUploading} onClick={() => photosInput.current.click()}>
            Choose photos
          </button>
          <button type="button" className="import-modal-secondary" disabled={isUploading} onClick={() => folderInput.current.click()}>
            Choose folder
          </button>
        </div>
        <input ref={photosInput} type="file" accept={photoFileTypes} multiple hidden aria-label="Photos" onChange={pick} />
        <input ref={folderInput} type="file" webkitdirectory="" hidden aria-label="Folder" onChange={pick} />
        <small>JPEG, PNG or WebP. Photos in subfolders are added too.</small>
      </div>
      <div className="photo-picker-status" role="status">
        {progress && (
          <>
            <p>
              Uploading {progress.current} of {progress.total}…
              <button type="button" className="photo-panel-link" onClick={upload.stop}>Stop</button>
            </p>
            <progress max={progress.total} value={progress.current} />
          </>
        )}
        {!isUploading && result.added + result.repeated > 0 && (
          <p>
            {photoCount(result.added)} added.
            {result.repeated > 0 && ` ${photoCount(result.repeated)} already here.`}
          </p>
        )}
        {!isUploading && photos.length > 0 && (
          <p>
            {photoCount(photos.length)} to upload
            <button type="button" className="photo-panel-link" onClick={upload.clear}>Clear</button>
          </p>
        )}
        {!isUploading && skipped > 0 && (
          <p className="import-modal-subtitle">
            {photos.length ? '' : 'No photos to upload. '}Other files skipped: {skipped}.
          </p>
        )}
      </div>
      {readError && <p className="import-modal-error" role="alert">{readError}</p>}
      {result.failures.length > 0 && (
        <ul className="import-modal-error photo-picker-failures" role="alert">
          {result.failures.slice(0, shownFailures).map(({ path, error }, index) => <li key={`${index}-${path}`}>{path}: {error}</li>)}
          {hiddenFailures > 0 && <li>And {hiddenFailures} more.</li>}
        </ul>
      )}
    </>
  );
}

PhotoPicker.propTypes = {
  upload: PropTypes.shape({
    photos: PropTypes.arrayOf(PropTypes.object).isRequired,
    skipped: PropTypes.number.isRequired,
    progress: PropTypes.shape({ current: PropTypes.number.isRequired, total: PropTypes.number.isRequired }),
    result: PropTypes.shape({
      added: PropTypes.number.isRequired,
      repeated: PropTypes.number.isRequired,
      failures: PropTypes.arrayOf(PropTypes.shape({ path: PropTypes.string.isRequired, error: PropTypes.string.isRequired })).isRequired,
    }).isRequired,
    readError: PropTypes.string.isRequired,
    isUploading: PropTypes.bool.isRequired,
    add: PropTypes.func.isRequired,
    clear: PropTypes.func.isRequired,
    stop: PropTypes.func.isRequired,
  }).isRequired,
};

export default PhotoPicker;
