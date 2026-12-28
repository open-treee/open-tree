import PropTypes from 'prop-types';
import RecordDialog from './RecordDialog';

const descriptionRows = 3;
const textRows = 14;

function MediaItemModal({ mediaKind, item, path, onSaved, onClose }) {
  const { kind, noun, accept, formats, bodyLabel } = mediaKind;
  const isWritten = !accept;
  const needsFile = !isWritten && !item;

  return (
    <RecordDialog
      title={`${item ? 'Edit' : 'Add'} ${noun}`}
      className={isWritten ? 'media-text-modal' : ''}
      path={path}
      item={item}
      hasUpload={needsFile}
      onSaved={onSaved}
      onClose={onClose}
    >
      {(isSaving) => (
        <>
          {!item && <input type="hidden" name="media_item[kind]" value={kind} />}
          {needsFile && (
            <label>
              File
              <input type="file" name="media_item[file]" accept={accept} required disabled={isSaving} />
              <small>{formats}</small>
            </label>
          )}
          <label>
            Title
            <input type="text" name="media_item[title]" defaultValue={item?.title || ''} readOnly={isSaving} />
          </label>
          <label>
            {bodyLabel}
            <textarea
              name="media_item[body]"
              rows={isWritten ? textRows : descriptionRows}
              defaultValue={item?.body || ''}
              required={isWritten}
              readOnly={isSaving}
            />
          </label>
        </>
      )}
    </RecordDialog>
  );
}

MediaItemModal.propTypes = {
  mediaKind: PropTypes.shape({
    kind: PropTypes.string.isRequired,
    noun: PropTypes.string.isRequired,
    accept: PropTypes.string,
    formats: PropTypes.string,
    bodyLabel: PropTypes.string.isRequired,
  }).isRequired,
  item: PropTypes.shape({ id: PropTypes.number.isRequired, title: PropTypes.string, body: PropTypes.string }),
  path: PropTypes.string.isRequired,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default MediaItemModal;
