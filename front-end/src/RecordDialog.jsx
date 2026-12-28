import { useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import FormDialog from './FormDialog';

function RecordDialog({ path, item, hasUpload = false, onSaved, onClose, children, ...dialog }) {
  const [progress, setProgress] = useState(0);

  const save = async (form) => {
    setProgress(0);
    const { data } = item
      ? await axios.patch(`${path}/${item.id}`, form)
      : await axios.post(path, form, { onUploadProgress: (upload) => setProgress(upload.progress ?? 0) });
    await onSaved(data);
    onClose();
  };

  return (
    <FormDialog {...dialog} onSubmit={save} onClose={onClose}>
      {(isSaving) => (
        <>
          {children(isSaving)}
          {isSaving && hasUpload && <progress value={progress} aria-label="Upload progress" />}
        </>
      )}
    </FormDialog>
  );
}

RecordDialog.propTypes = {
  path: PropTypes.string.isRequired,
  item: PropTypes.shape({ id: PropTypes.oneOfType([PropTypes.number, PropTypes.string]).isRequired }),
  hasUpload: PropTypes.bool,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
  children: PropTypes.func.isRequired,
};

export default RecordDialog;
