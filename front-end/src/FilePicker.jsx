import { useRef } from 'react';
import PropTypes from 'prop-types';
import { pickedFiles } from './fileEntries';
import { shortcutLabel } from './shortcuts';

const shownFailures = 5;
const pasteKeys = shortcutLabel({ name: 'V' });

function FilePicker({ upload }) {
  const filesInput = useRef(null);
  const folderInput = useRef(null);
  const { kind, accepted, skipped, progress, result, readError, isUploading } = upload;
  const hiddenFailures = result.failures.length - shownFailures;

  const pick = ({ target }) => {
    upload.add(pickedFiles(target.files));
    target.value = '';
  };

  return (
    <>
      <div className="file-picker">
        <p>Drop {kind.plural} or folders here, or paste copied {kind.plural} with {pasteKeys}</p>
        <div className="file-picker-actions">
          <button type="button" className="import-modal-secondary" disabled={isUploading} onClick={() => filesInput.current.click()}>
            Choose {kind.plural}
          </button>
          <button type="button" className="import-modal-secondary" disabled={isUploading} onClick={() => folderInput.current.click()}>
            Choose folder
          </button>
        </div>
        <input ref={filesInput} type="file" accept={kind.types} multiple hidden aria-label="Files" onChange={pick} />
        <input ref={folderInput} type="file" webkitdirectory="" hidden aria-label="Folder" onChange={pick} />
        <small>{kind.formats} Subfolders are added too.</small>
      </div>
      <div className="file-picker-status" role="status">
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
            {kind.count(result.added)} added.
            {result.repeated > 0 && ` ${kind.count(result.repeated)} already here.`}
          </p>
        )}
        {!isUploading && accepted.length > 0 && (
          <p>
            {kind.count(accepted.length)} to upload
            <button type="button" className="photo-panel-link" onClick={upload.clear}>Clear</button>
          </p>
        )}
        {!isUploading && skipped > 0 && (
          <p className="import-modal-subtitle">
            {accepted.length ? '' : `No ${kind.plural} to upload. `}Other files skipped: {skipped}.
          </p>
        )}
      </div>
      {readError && <p className="import-modal-error" role="alert">{readError}</p>}
      {result.failures.length > 0 && (
        <ul className="import-modal-error file-picker-failures" role="alert">
          {result.failures.slice(0, shownFailures).map(({ path, error }, index) => <li key={`${index}-${path}`}>{path}: {error}</li>)}
          {hiddenFailures > 0 && <li>And {hiddenFailures} more.</li>}
        </ul>
      )}
    </>
  );
}

FilePicker.propTypes = {
  upload: PropTypes.shape({
    kind: PropTypes.shape({
      plural: PropTypes.string.isRequired,
      types: PropTypes.string.isRequired,
      formats: PropTypes.string.isRequired,
      count: PropTypes.func.isRequired,
    }).isRequired,
    accepted: PropTypes.arrayOf(PropTypes.object).isRequired,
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

export default FilePicker;
